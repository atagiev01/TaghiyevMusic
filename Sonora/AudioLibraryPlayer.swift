import AVFoundation
import Combine
import Foundation
import MediaPlayer

struct Track: Identifiable {
    let url: URL
    let title: String

    var id: String { url.absoluteString }
}

@MainActor
final class AudioLibraryPlayer: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published private(set) var tracks: [Track] = []
    @Published private(set) var currentIndex: Int?
    @Published private(set) var isPlaying = false
    @Published private(set) var currentTime: TimeInterval = 0
    @Published private(set) var duration: TimeInterval = 0
    @Published var isShuffling = false
    @Published var isRepeating = false
    @Published var volume: Float = 0.8 {
        didSet { audioPlayer?.volume = volume }
    }
    @Published var errorMessage: String?
    @Published private(set) var favoriteTrackIDs: Set<String>

    var currentTrack: Track? {
        guard let currentIndex, tracks.indices.contains(currentIndex) else { return nil }
        return tracks[currentIndex]
    }

    private var audioPlayer: AVAudioPlayer?
    private var notificationObservers = Set<AnyCancellable>()
    private var wasPlayingBeforeInterruption = false
    private var didLoadLibrary = false

    override init() {
        favoriteTrackIDs = Set(UserDefaults.standard.stringArray(forKey: "favoriteTrackIDs") ?? [])
        super.init()
        configureRemoteCommands()
        observeAudioSession()
    }

    func loadLibrary() {
        guard !didLoadLibrary else { return }
        do {
            let directory = try libraryDirectory()
            let files = try FileManager.default.contentsOfDirectory(
                at: directory,
                includingPropertiesForKeys: nil
            )
            tracks = files
                .map { Track(url: $0, title: trackTitle(for: $0)) }
                .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }

            didLoadLibrary = true
            if !tracks.isEmpty {
                selectTrack(at: 0, autoplay: false)
            }
        } catch {
            errorMessage = "Musiqi kitabxanası açıla bilmədi: \(error.localizedDescription)"
        }
    }

    func importFiles(_ urls: [URL]) {
        do {
            let directory = try libraryDirectory()
            for url in urls {
                let hasAccess = url.startAccessingSecurityScopedResource()
                defer {
                    if hasAccess {
                        url.stopAccessingSecurityScopedResource()
                    }
                }

                let destination = directory.appendingPathComponent(
                    "\(UUID().uuidString)__\(url.lastPathComponent)"
                )
                do {
                    try FileManager.default.copyItem(at: url, to: destination)
                    tracks.append(Track(url: destination, title: url.deletingPathExtension().lastPathComponent))
                } catch {
                    errorMessage = "“\(url.lastPathComponent)” əlavə edilmədi: \(error.localizedDescription)"
                }
            }

            if currentTrack == nil, !tracks.isEmpty {
                selectTrack(at: 0, autoplay: false)
            }
        } catch {
            errorMessage = "Mahnı əlavə edilə bilmədi: \(error.localizedDescription)"
        }
    }

    func togglePlayback() {
        if isPlaying {
            pause()
            return
        }

        play()
    }

    func play() {
        guard currentTrack != nil else {
            errorMessage = "Əvvəlcə Files tətbiqindən mahnı əlavə edin."
            return
        }

        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
            if audioPlayer == nil, let currentIndex {
                selectTrack(at: currentIndex, autoplay: false)
            }
            guard audioPlayer?.play() == true else {
                errorMessage = "Bu audio faylı səsləndirilə bilmədi."
                return
            }
            isPlaying = true
            updateNowPlayingInfo()
        } catch {
            errorMessage = "Səs başladılmadı: \(error.localizedDescription)"
        }
    }

    func pause() {
        audioPlayer?.pause()
        isPlaying = false
        updateProgress()
        updateNowPlayingInfo()
    }

    func updateProgress() {
        guard let audioPlayer else { return }
        currentTime = audioPlayer.currentTime
        duration = audioPlayer.duration
        updateNowPlayingInfo()
    }

    func seek(to time: TimeInterval) {
        guard let audioPlayer else { return }
        let target = min(max(time, 0), audioPlayer.duration)
        audioPlayer.currentTime = target
        currentTime = target
    }

    func nextTrack() {
        guard !tracks.isEmpty else { return }
        let shouldContinue = isPlaying
        let nextIndex: Int
        if isShuffling, tracks.count > 1, let currentIndex {
            nextIndex = tracks.indices.filter { $0 != currentIndex }.randomElement() ?? 0
        } else {
            nextIndex = ((currentIndex ?? -1) + 1) % tracks.count
        }
        selectTrack(at: nextIndex, autoplay: shouldContinue)
    }

    func previousTrack() {
        guard !tracks.isEmpty else { return }
        if currentTime > 3 {
            seek(to: 0)
            return
        }
        let shouldContinue = isPlaying
        let previousIndex = ((currentIndex ?? 0) - 1 + tracks.count) % tracks.count
        selectTrack(at: previousIndex, autoplay: shouldContinue)
    }

    func playTrack(at index: Int) {
        selectTrack(at: index, autoplay: true)
    }

    func isFavorite(_ track: Track?) -> Bool {
        guard let track else { return false }
        return favoriteTrackIDs.contains(track.id)
    }

    func toggleFavorite(_ track: Track?) {
        guard let track else { return }
        if favoriteTrackIDs.contains(track.id) {
            favoriteTrackIDs.remove(track.id)
        } else {
            favoriteTrackIDs.insert(track.id)
        }
        UserDefaults.standard.set(Array(favoriteTrackIDs), forKey: "favoriteTrackIDs")
    }

    func removeTrack(at index: Int) {
        guard tracks.indices.contains(index) else { return }
        let track = tracks[index]
        let wasCurrentTrack = track.id == currentTrack?.id
        let shouldContinue = isPlaying

        do {
            try FileManager.default.removeItem(at: track.url)
        } catch {
            errorMessage = "“\(track.title)” silinə bilmədi: \(error.localizedDescription)"
            return
        }

        tracks.remove(at: index)
        favoriteTrackIDs.remove(track.id)
        UserDefaults.standard.set(Array(favoriteTrackIDs), forKey: "favoriteTrackIDs")

        if wasCurrentTrack {
            audioPlayer?.stop()
            audioPlayer = nil
            isPlaying = false
            currentIndex = nil
            currentTime = 0
            duration = 0
            if !tracks.isEmpty {
                selectTrack(at: min(index, tracks.count - 1), autoplay: shouldContinue)
            } else {
                MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
            }
        } else if let currentIndex, currentIndex > index {
            self.currentIndex = currentIndex - 1
        }
    }

    func clearError() {
        errorMessage = nil
    }

    private func selectTrack(at index: Int, autoplay: Bool) {
        guard tracks.indices.contains(index) else { return }
        audioPlayer?.stop()
        isPlaying = false

        do {
            let player = try AVAudioPlayer(contentsOf: tracks[index].url)
            player.delegate = self
            player.volume = volume
            player.prepareToPlay()
            audioPlayer = player
            currentIndex = index
            currentTime = 0
            duration = player.duration
            updateNowPlayingInfo()
            if autoplay {
                play()
            }
        } catch {
            audioPlayer = nil
            currentIndex = index
            currentTime = 0
            duration = 0
            errorMessage = "Mahnı açıla bilmədi: \(error.localizedDescription)"
            updateNowPlayingInfo()
        }
    }

    private func libraryDirectory() throws -> URL {
        guard let documents = FileManager.default.urls(
            for: .documentDirectory,
            in: .userDomainMask
        ).first else {
            throw CocoaError(.fileNoSuchFile)
        }

        let directory = documents.appendingPathComponent("ImportedMusic", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    private func trackTitle(for url: URL) -> String {
        let filename = url.deletingPathExtension().lastPathComponent
        if let separator = filename.range(of: "__") {
            return String(filename[separator.upperBound...])
        }

        let prefix = String(filename.prefix(36))
        guard UUID(uuidString: prefix) != nil, filename.dropFirst(36).first == "-" else {
            return filename
        }
        return String(filename.dropFirst(37))
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor [weak self] in
            self?.handlePlaybackFinished(successfully: flag)
        }
    }

    private func handlePlaybackFinished(successfully flag: Bool) {
        guard flag else {
            isPlaying = false
            return
        }

        if isRepeating {
            audioPlayer?.currentTime = 0
            isPlaying = audioPlayer?.play() == true
            currentTime = 0
            updateNowPlayingInfo()
        } else {
            nextTrackAfterFinish()
        }
    }

    private func nextTrackAfterFinish() {
        guard !tracks.isEmpty else { return }
        let nextIndex: Int
        if isShuffling, tracks.count > 1, let currentIndex {
            nextIndex = tracks.indices.filter { $0 != currentIndex }.randomElement() ?? 0
        } else {
            nextIndex = ((currentIndex ?? -1) + 1) % tracks.count
        }
        selectTrack(at: nextIndex, autoplay: true)
    }

    private func updateNowPlayingInfo() {
        guard let currentTrack else {
            MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
            return
        }

        MPNowPlayingInfoCenter.default().nowPlayingInfo = [
            MPMediaItemPropertyTitle: currentTrack.title,
            MPMediaItemPropertyArtist: "TaghiyevMusic",
            MPMediaItemPropertyAlbumTitle: "Musiqi kitabxanası",
            MPNowPlayingInfoPropertyElapsedPlaybackTime: currentTime,
            MPMediaItemPropertyPlaybackDuration: duration,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0
        ]
        MPNowPlayingInfoCenter.default().playbackState = isPlaying ? .playing : .paused
    }

    private func configureRemoteCommands() {
        let commands = MPRemoteCommandCenter.shared()
        commands.playCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.play() }
            return .success
        }
        commands.pauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.pause() }
            return .success
        }
        commands.togglePlayPauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.togglePlayback() }
            return .success
        }
        commands.nextTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.nextTrack() }
            return .success
        }
        commands.previousTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.previousTrack() }
            return .success
        }
        commands.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let event = event as? MPChangePlaybackPositionCommandEvent else { return .commandFailed }
            Task { @MainActor in self?.seek(to: event.positionTime) }
            return .success
        }
    }

    private func observeAudioSession() {
        NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification)
            .sink { [weak self] notification in
                guard
                    let rawType = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                let type = AVAudioSession.InterruptionType(rawValue: rawType)
                else { return }
            let optionsRawValue = notification.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0
                let shouldResume = AVAudioSession.InterruptionOptions(rawValue: optionsRawValue)
                    .contains(.shouldResume)
                Task { @MainActor in
                    self?.handleInterruption(type, shouldResume: shouldResume)
                }
            }
            .store(in: &notificationObservers)

        NotificationCenter.default.publisher(for: AVAudioSession.routeChangeNotification)
            .sink { [weak self] notification in
                guard
                    let rawReason = notification.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt,
                    AVAudioSession.RouteChangeReason(rawValue: rawReason) == .oldDeviceUnavailable
                else { return }
                Task { @MainActor in self?.pause() }
            }
            .store(in: &notificationObservers)
    }

    private func handleInterruption(
        _ type: AVAudioSession.InterruptionType?,
        shouldResume: Bool
    ) {
        switch type {
        case .began:
            wasPlayingBeforeInterruption = isPlaying
            pause()
        case .ended:
            if wasPlayingBeforeInterruption, shouldResume {
                play()
            }
            wasPlayingBeforeInterruption = false
        default:
            break
        }
    }
}
