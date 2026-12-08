import Combine
import AVKit
import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var player = AudioLibraryPlayer()
    @State private var isImporting = false
    @State private var selectedPage = 0
    @State private var isQueuePresented = false

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            Color(red: 0.94, green: 0.92, blue: 0.87)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                TabView(selection: $selectedPage) {
                    playerPage.tag(0)
                    libraryPage.tag(1)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                pageIndicator
                    .padding(.bottom, 8)
            }
        }
        .preferredColorScheme(.light)
        .task {
            player.loadLibrary()
        }
        .onReceive(timer) { _ in
            player.updateProgress()
        }
        .fileImporter(
            isPresented: $isImporting,
            allowedContentTypes: [.audio],
            allowsMultipleSelection: true
        ) { result in
            switch result {
            case .success(let urls):
                player.importFiles(urls)
            case .failure(let error):
                if !(error is CancellationError) {
                    player.errorMessage = "Fayl seçilmədi: \(error.localizedDescription)"
                }
            }
        }
        .alert(
            "Audio xətası",
            isPresented: Binding(
                get: { player.errorMessage != nil },
                set: { if !$0 { player.clearError() } }
            )
        ) {
            Button("Bağla", role: .cancel) {
                player.clearError()
            }
        } message: {
            Text(player.errorMessage ?? "")
        }
        .sheet(isPresented: $isQueuePresented) {
            QueueSheet(
                tracks: player.tracks,
                currentTrackID: player.currentTrack?.id,
                onSelect: { index in
                    player.playTrack(at: index)
                    isQueuePresented = false
                }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
            .preferredColorScheme(.dark)
        }
    }

    private var playerPage: some View {
        VStack(spacing: 0) {
            playerNavigationBar
                .padding(.horizontal, 22)
                .padding(.top, 8)
                .padding(.bottom, 8)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 18) {
                    RetroArtwork(
                        trackTitle: player.currentTrack?.title ?? "Mahnı seçin",
                        trackNumber: player.currentIndex.map { String(format: "%02d", $0 + 1) } ?? "--",
                        isPlaying: player.isPlaying
                    )
                    .aspectRatio(1.36, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(.white.opacity(0.16), lineWidth: 1)
                    }
                    .frame(maxWidth: .infinity)

                    playbackDetails
                        .frame(maxWidth: 430)

                    waveformSection
                    transportControls
                    speakerGrille
                    audioUtilities
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 22)
                .padding(.top, 8)
                .padding(.bottom, 16)
            }

            queuePreview
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .padding(.bottom, 6)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.ignoresSafeArea())
    }

    private var libraryPage: some View {
        VStack(spacing: 0) {
            header(for: 1)
                .padding(.horizontal, 22)
                .padding(.top, 8)
                .padding(.bottom, 16)

            ScrollView(.vertical, showsIndicators: false) {
                librarySection
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 22)
                    .padding(.bottom, 16)
            }

            if player.currentTrack != nil {
                miniPlayer
                    .frame(maxWidth: 430)
                    .padding(.horizontal, 22)
                    .padding(.top, 8)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func header(for page: Int) -> some View {
        HStack(alignment: .center) {
            HStack(spacing: 9) {
                ZStack {
                    RoundedRectangle(cornerRadius: 9)
                        .fill(Color(red: 0.78, green: 0.31, blue: 0.20))
                        .frame(width: 34, height: 34)
                    Image(systemName: "waveform")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 1) {
                    Text("TAGHIYEV MUSIC")
                        .font(.system(size: 15, weight: .black, design: .rounded))
                        .tracking(2.2)
                    Text("PERSONAL PLAYER")
                        .font(.system(size: 8, weight: .bold, design: .monospaced))
                        .tracking(1.3)
                        .foregroundStyle(page == 0 ? .white.opacity(0.65) : .secondary)
                }
            }

            Spacer()

            if page == 1 {
                Button {
                    withAnimation(.spring(response: 0.38, dampingFraction: 0.9)) {
                        selectedPage = 0
                    }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(page == 0 ? .white : Color(red: 0.13, green: 0.14, blue: 0.13))
                        .frame(width: 32, height: 36)
                }
                .accessibilityLabel("Pleyerə qayıt")
            }

            Button {
                if page == 0 {
                    withAnimation(.spring(response: 0.38, dampingFraction: 0.9)) {
                        selectedPage = 1
                    }
                } else {
                    isImporting = true
                }
            } label: {
                Image(systemName: page == 0 ? "music.note.list" : "plus")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(Color(red: 0.78, green: 0.31, blue: 0.20), in: Circle())
            }
            .accessibilityLabel(page == 0 ? "Mahnı kitabxanasını aç" : "Files-dan mahnı əlavə et")
        }
        .foregroundStyle(Color(red: 0.13, green: 0.14, blue: 0.13))
        .padding(.bottom, 2)
    }

    private var pageIndicator: some View {
        HStack(spacing: 8) {
            ForEach(0..<2, id: \.self) { page in
                Capsule()
                    .fill(
                        selectedPage == page
                            ? Color(red: 0.78, green: 0.31, blue: 0.20)
                            : (selectedPage == 0 ? .white.opacity(0.3) : Color(red: 0.13, green: 0.14, blue: 0.13).opacity(0.18))
                    )
                    .frame(width: selectedPage == page ? 18 : 6, height: 6)
            }

            Text("SƏHİFƏ DƏYİŞMƏK ÜÇÜN SÜRÜŞDÜR")
                .font(.system(size: 8, weight: .bold, design: .monospaced))
                .tracking(0.8)
                .foregroundStyle(selectedPage == 0 ? .white.opacity(0.65) : .secondary)
                .padding(.leading, 3)
        }
        .frame(maxWidth: .infinity)
        .animation(.spring(response: 0.38, dampingFraction: 0.86), value: selectedPage)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Səhifələr arasında keçmək üçün sürüşdürün")
    }

    @ViewBuilder
    private var miniPlayer: some View {
        if let track = player.currentTrack {
            VStack(spacing: 9) {
                HStack(spacing: 10) {
                    Button {
                        withAnimation(.spring(response: 0.38, dampingFraction: 0.9)) {
                            selectedPage = 0
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(track.title)
                                .font(.system(size: 13, weight: .semibold))
                                .lineLimit(1)
                                .foregroundStyle(Color(red: 0.13, green: 0.14, blue: 0.13))
                            HStack(spacing: 5) {
                                if player.isPlaying {
                                    EqualizerBars(
                                        isPlaying: true,
                                        tint: Color(red: 0.78, green: 0.31, blue: 0.20),
                                        barCount: 4,
                                        maxHeight: 10
                                    )
                                }
                                Text(player.isPlaying ? "İNDİ SƏSLƏNİR" : "DAYANDIRILIB")
                                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                                    .tracking(1)
                                    .foregroundStyle(Color(red: 0.61, green: 0.37, blue: 0.27))
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Tam pleyerə qayıt: \(track.title)")

                    miniPlayerButton(
                        symbol: "backward.end.fill",
                        label: "Əvvəlki mahnı",
                        action: player.previousTrack
                    )
                    miniPlayerButton(
                        symbol: player.isPlaying ? "pause.fill" : "play.fill",
                        label: player.isPlaying ? "Dayandır" : "Davam et",
                        action: player.togglePlayback
                    )
                    miniPlayerButton(
                        symbol: "forward.end.fill",
                        label: "Növbəti mahnı",
                        action: player.nextTrack
                    )
                }

                ProgressView(
                    value: player.duration > 0 ? player.currentTime / player.duration : 0
                )
                .tint(Color(red: 0.78, green: 0.31, blue: 0.20))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(.white.opacity(0.82), in: RoundedRectangle(cornerRadius: 18))
            .overlay {
                RoundedRectangle(cornerRadius: 18)
                    .stroke(Color.black.opacity(0.06), lineWidth: 1)
            }
        }
    }

    private func miniPlayerButton(
        symbol: String,
        label: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color(red: 0.13, green: 0.14, blue: 0.13))
                .frame(width: 34, height: 36)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private var playerNavigationBar: some View {
        HStack {
            Button {
                withAnimation(.spring(response: 0.38, dampingFraction: 0.9)) {
                    selectedPage = 1
                }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .frame(width: 38, height: 38)
                    .background(.white.opacity(0.09), in: Circle())
            }
            .accessibilityLabel("Kitabxanaya qayıt")

            Spacer()

            VStack(spacing: 4) {
                Text("TAGHIYEV MUSIC")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .tracking(1.3)
                    .foregroundStyle(.white)

                HStack(spacing: 5) {
                    Circle()
                        .fill(player.isPlaying ? Color(red: 0.95, green: 0.26, blue: 0.28) : .white.opacity(0.4))
                        .frame(width: 5, height: 5)
                    Text(player.isPlaying ? "PLAYING" : "PAUSED")
                        .font(.system(size: 8, weight: .bold, design: .monospaced))
                        .tracking(0.8)
                        .foregroundStyle(player.isPlaying ? Color(red: 0.98, green: 0.42, blue: 0.42) : .white.opacity(0.55))
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(.white.opacity(0.07), in: Capsule())
            }

            Spacer()

            Menu {
                Button {
                    isQueuePresented = true
                } label: {
                    Label("Növbəti mahnılar", systemImage: "list.bullet")
                }

                Button {
                    isImporting = true
                } label: {
                    Label("Mahnı əlavə et", systemImage: "plus")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white.opacity(0.85))
                    .frame(width: 38, height: 38)
                    .background(.white.opacity(0.09), in: Circle())
            }
            .accessibilityLabel("Daha çox seçim")
        }
        .frame(maxWidth: 430)
    }

    private var playbackDetails: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(player.currentTrack?.title ?? "Mahnı seçin")
                    .font(.system(size: 21, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(player.currentTrack == nil ? "Files-dan musiqi əlavə edin" : "Taghiyev")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.58))
            }

            Spacer(minLength: 8)

            Button {
                player.toggleFavorite(player.currentTrack)
            } label: {
                Image(systemName: player.isFavorite(player.currentTrack) ? "heart.fill" : "heart")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(player.isFavorite(player.currentTrack) ? Color.red : .white.opacity(0.8))
                    .frame(width: 38, height: 38)
            }
            .disabled(player.currentTrack == nil)
            .accessibilityLabel(
                player.isFavorite(player.currentTrack) ? "Seçilmişlərdən sil" : "Seçilmişlərə əlavə et"
            )

            if let track = player.currentTrack {
                ShareLink(item: track.url) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(.white.opacity(0.8))
                        .frame(width: 34, height: 38)
                }
                .accessibilityLabel("Mahnını paylaş")
            }
        }
    }

    private var waveformSection: some View {
        VStack(spacing: 5) {
            WaveformSeekBar(
                currentTime: player.currentTime,
                duration: player.duration,
                isPlaying: player.isPlaying,
                onSeek: player.seek(to:)
            )
            .frame(height: 44)

            HStack {
                Text(timeString(player.currentTime))
                Spacer()
                Text("-\(timeString(max(player.duration - player.currentTime, 0)))")
            }
            .font(.system(size: 10, weight: .medium, design: .monospaced))
            .foregroundStyle(.white.opacity(0.55))
        }
    }

    private var transportControls: some View {
        HStack(spacing: 7) {
            transportButton(
                symbol: "backward.end.fill",
                label: "Əvvəlki mahnı",
                prominent: false,
                action: player.previousTrack
            )
            transportButton(
                symbol: player.isPlaying ? "pause.fill" : "play.fill",
                label: player.isPlaying ? "Dayandır" : "Səsləndir",
                prominent: true,
                action: player.togglePlayback
            )
            transportButton(
                symbol: "forward.end.fill",
                label: "Növbəti mahnı",
                prominent: false,
                action: player.nextTrack
            )
        }
        .frame(height: 62)
    }

    private func transportButton(
        symbol: String,
        label: String,
        prominent: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: prominent ? 22 : 18, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(
                    prominent ? Color.white.opacity(0.14) : Color.white.opacity(0.07),
                    in: RoundedRectangle(cornerRadius: 13)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 13)
                        .stroke(.white.opacity(0.07), lineWidth: 1)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private var speakerGrille: some View {
        Canvas { context, size in
            let columns = max(1, Int(size.width / 7))
            for row in 0..<2 {
                for column in 0..<columns {
                    let point = CGRect(
                        x: CGFloat(column) * (size.width / CGFloat(columns)),
                        y: CGFloat(row) * 6 + 3,
                        width: 2,
                        height: 2
                    )
                    context.fill(Path(ellipseIn: point), with: .color(.white.opacity(0.18)))
                }
            }
        }
        .frame(height: 14)
        .accessibilityHidden(true)
    }

    private var audioUtilities: some View {
        HStack(spacing: 12) {
            utilityButton(symbol: "shuffle", isActive: player.isShuffling) {
                player.isShuffling.toggle()
            }

            Image(systemName: player.volume == 0 ? "speaker.slash.fill" : "speaker.fill")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white.opacity(0.7))

            Slider(
                value: Binding(
                    get: { Double(player.volume) },
                    set: { player.volume = Float($0) }
                ),
                in: 0...1
            )
            .tint(.white.opacity(0.8))
            .frame(maxWidth: 130)
            .accessibilityLabel("Səs səviyyəsi")

            utilityButton(symbol: "repeat", isActive: player.isRepeating) {
                player.isRepeating.toggle()
            }

            AirPlayRoutePicker()
                .frame(width: 28, height: 30)
                .accessibilityLabel("Audio çıxışını seç")
        }
        .frame(maxWidth: 430)
    }

    private func utilityButton(
        symbol: String,
        isActive: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(isActive ? Color(red: 0.98, green: 0.42, blue: 0.32) : .white.opacity(0.68))
                .frame(width: 28, height: 30)
        }
        .buttonStyle(.plain)
    }

    private var queuePreview: some View {
        Button {
            isQueuePresented = true
        } label: {
            HStack(spacing: 11) {
                RoundedRectangle(cornerRadius: 7)
                    .fill(Color.white.opacity(0.12))
                    .frame(width: 40, height: 40)
                    .overlay {
                        Image(systemName: "music.note.list")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(.white.opacity(0.8))
                    }

                VStack(alignment: .leading, spacing: 3) {
                    Text("UP NEXT")
                        .font(.system(size: 8, weight: .medium, design: .monospaced))
                        .tracking(0.8)
                        .foregroundStyle(.white.opacity(0.5))
                    Text(nextTrackPreview?.title ?? "Növbədə mahnı yoxdur")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.9))
                        .lineLimit(1)
                    Text("Növbəni aç")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(.white.opacity(0.45))
                }

                Spacer()

                Image(systemName: "chevron.up")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.55))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
            .overlay {
                RoundedRectangle(cornerRadius: 14)
                    .stroke(.white.opacity(0.08), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .disabled(player.tracks.isEmpty)
        .frame(maxWidth: 430)
    }

    private var nextTrackPreview: Track? {
        guard !player.tracks.isEmpty else { return nil }
        if player.isShuffling, player.tracks.count > 1 {
            return player.tracks.first { $0.id != player.currentTrack?.id }
        }
        let nextIndex = ((player.currentIndex ?? -1) + 1) % player.tracks.count
        return player.tracks[nextIndex]
    }

    private var librarySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("MƏNİM KİTABXANAM")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .tracking(1.5)
                Spacer()
                Text("\(player.tracks.count) MAHNI")
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .foregroundStyle(.secondary)
            }
            .foregroundStyle(Color(red: 0.13, green: 0.14, blue: 0.13))
            .padding(.horizontal, 4)

            if player.tracks.isEmpty {
                Text("Mahnıları əlavə etmək üçün yuxarıdakı + düyməsinə toxun.")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(.white.opacity(0.65), in: RoundedRectangle(cornerRadius: 16))
            } else {
                LazyVStack(spacing: 7) {
                    ForEach(Array(player.tracks.enumerated()), id: \.element.id) { item in
                        LibraryTrackRow(
                            title: item.element.title,
                            fileType: item.element.url.pathExtension.uppercased(),
                            isSelected: player.currentIndex == item.offset,
                            isPlaying: player.isPlaying && player.currentIndex == item.offset,
                            onSelect: {
                                if player.currentIndex == item.offset {
                                    player.togglePlayback()
                                } else {
                                    player.playTrack(at: item.offset)
                                }
                            },
                            onDelete: {
                                player.removeTrack(at: item.offset)
                            }
                        )
                    }
                }
            }
        }
        .frame(maxWidth: 430)
    }

    private func timeString(_ seconds: TimeInterval) -> String {
        let value = max(0, Int(seconds))
        return "\(value / 60):\(String(format: "%02d", value % 60))"
    }
}

private struct WaveformSeekBar: View {
    let currentTime: TimeInterval
    let duration: TimeInterval
    let isPlaying: Bool
    let onSeek: (TimeInterval) -> Void

    var body: some View {
        GeometryReader { geometry in
            let progress = duration > 0 ? min(max(currentTime / duration, 0), 1) : 0

            ZStack(alignment: .leading) {
                TimelineView(.animation(minimumInterval: 0.1, paused: !isPlaying)) { context in
                    Canvas { canvas, size in
                        let count = 64
                        let gap: CGFloat = 2
                        let barWidth = (size.width - CGFloat(count - 1) * gap) / CGFloat(count)
                        let time = context.date.timeIntervalSinceReferenceDate

                        for index in 0..<count {
                            let wave = abs(
                                sin(Double(index) * 0.39)
                                    * cos(Double(index) * 0.17 + 0.8)
                            )
                            let pulse = isPlaying
                                ? 0.82 + 0.18 * abs(sin(time * 2.8 + Double(index) * 0.23))
                                : 1
                            let height = max(4, CGFloat(0.2 + wave * 0.8) * pulse * size.height)
                            let x = CGFloat(index) * (barWidth + gap)
                            let rect = CGRect(
                                x: x,
                                y: (size.height - height) / 2,
                                width: barWidth,
                                height: height
                            )
                            let played = Double(index) / Double(count) <= progress
                            canvas.fill(
                                Path(roundedRect: rect, cornerSize: CGSize(width: 1.5, height: 1.5)),
                                with: .color(played ? .white : .white.opacity(0.24))
                            )
                        }
                    }
                }

                Rectangle()
                    .fill(.white)
                    .frame(width: 2, height: geometry.size.height + 8)
                    .offset(x: max(CGFloat(progress) * geometry.size.width - 1, 0))
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        guard duration > 0, geometry.size.width > 0 else { return }
                        let fraction = min(max(gesture.location.x / geometry.size.width, 0), 1)
                        onSeek(fraction * duration)
                    }
            )
        }
    }
}

private struct AirPlayRoutePicker: UIViewRepresentable {
    func makeUIView(context: Context) -> AVRoutePickerView {
        let picker = AVRoutePickerView()
        picker.tintColor = .white
        picker.activeTintColor = UIColor(red: 0.98, green: 0.42, blue: 0.32, alpha: 1)
        picker.prioritizesVideoDevices = false
        return picker
    }

    func updateUIView(_ picker: AVRoutePickerView, context: Context) {}
}

private struct QueueSheet: View {
    @Environment(\.dismiss) private var dismiss

    let tracks: [Track]
    let currentTrackID: String?
    let onSelect: (Int) -> Void

    var body: some View {
        NavigationStack {
            List(Array(tracks.enumerated()), id: \.element.id) { item in
                Button {
                    onSelect(item.offset)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: item.element.id == currentTrackID ? "waveform" : "music.note")
                            .foregroundStyle(item.element.id == currentTrackID ? Color.orange : .secondary)
                            .frame(width: 24)
                        Text(item.element.title)
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                        Spacer()
                        if item.element.id == currentTrackID {
                            Text("İNDİ")
                                .font(.system(size: 9, weight: .bold, design: .monospaced))
                                .foregroundStyle(Color.orange)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .listRowBackground(Color.white.opacity(0.06))
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Color(red: 0.08, green: 0.09, blue: 0.11))
            .navigationTitle("Növbəti mahnılar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Hazırdır") {
                        dismiss()
                    }
                }
            }
        }
    }
}

private struct LibraryTrackRow: View {
    let title: String
    let fileType: String
    let isSelected: Bool
    let isPlaying: Bool
    let onSelect: () -> Void
    let onDelete: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 12) {
                Group {
                    if isPlaying {
                        EqualizerBars(
                            isPlaying: true,
                            tint: Color(red: 0.78, green: 0.31, blue: 0.20),
                            barCount: 5,
                            maxHeight: 17
                        )
                    } else {
                        Image(systemName: "music.note")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(isSelected ? Color(red: 0.78, green: 0.31, blue: 0.20) : .secondary)
                    }
                }
                .frame(width: 38, height: 38)
                .background(Color.black.opacity(0.045), in: RoundedRectangle(cornerRadius: 11))

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color(red: 0.13, green: 0.14, blue: 0.13))
                        .lineLimit(1)
                    Text(fileType.isEmpty ? "AUDIO" : fileType)
                        .font(.system(size: 9, weight: .medium, design: .monospaced))
                        .tracking(1)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color(red: 0.78, green: 0.31, blue: 0.20))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(
                isSelected ? Color.white : Color.white.opacity(0.62),
                in: RoundedRectangle(cornerRadius: 16)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isSelected ? Color.black.opacity(0.08) : .clear, lineWidth: 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button(role: .destructive, action: onDelete) {
                Label("Kitabxanadan sil", systemImage: "trash")
            }
        }
    }
}

private struct EqualizerBars: View {
    let isPlaying: Bool
    let tint: Color
    let barCount: Int
    let maxHeight: CGFloat

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.08, paused: !isPlaying)) { context in
            HStack(alignment: .center, spacing: 2) {
                ForEach(0..<barCount, id: \.self) { index in
                    let height = barHeight(for: index, at: context.date)
                    Capsule()
                        .fill(tint)
                        .frame(width: 3, height: height)
                        .animation(.easeInOut(duration: 0.08), value: height)
                }
            }
            .frame(height: maxHeight)
        }
        .accessibilityHidden(true)
    }

    private func barHeight(for index: Int, at date: Date) -> CGFloat {
        let phase = date.timeIntervalSinceReferenceDate * (4.2 + Double(index % 3) * 0.8)
            + Double(index) * 1.4
        let amplitude = (sin(phase) + 1) / 2
        return 3 + CGFloat(amplitude) * (maxHeight - 3)
    }
}

private struct RetroArtwork: View {
    let trackTitle: String
    let trackNumber: String
    let isPlaying: Bool

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size

            ZStack(alignment: .bottomLeading) {
                LinearGradient(
                    colors: [
                        Color(red: 0.36, green: 0.55, blue: 0.56),
                        Color(red: 0.73, green: 0.62, blue: 0.49),
                        Color(red: 0.86, green: 0.54, blue: 0.34)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )

                starField(in: size)

                Circle()
                    .fill(Color(red: 0.92, green: 0.68, blue: 0.28))
                    .frame(width: size.width * 0.35)
                    .position(x: size.width * 0.75, y: size.height * 0.38)
                    .overlay {
                        Circle()
                            .stroke(Color(red: 0.31, green: 0.37, blue: 0.35).opacity(0.65), lineWidth: 1)
                            .frame(width: size.width * 0.39)
                            .position(x: size.width * 0.75, y: size.height * 0.38)
                    }

                Path { path in
                    path.move(to: CGPoint(x: 0, y: size.height * 0.67))
                    path.addCurve(
                        to: CGPoint(x: size.width, y: size.height * 0.59),
                        control1: CGPoint(x: size.width * 0.25, y: size.height * 0.53),
                        control2: CGPoint(x: size.width * 0.72, y: size.height * 0.75)
                    )
                    path.addLine(to: CGPoint(x: size.width, y: size.height))
                    path.addLine(to: CGPoint(x: 0, y: size.height))
                    path.closeSubpath()
                }
                .fill(Color(red: 0.23, green: 0.34, blue: 0.35))

                Path { path in
                    path.move(to: CGPoint(x: 0, y: size.height * 0.8))
                    path.addCurve(
                        to: CGPoint(x: size.width, y: size.height * 0.76),
                        control1: CGPoint(x: size.width * 0.26, y: size.height * 0.72),
                        control2: CGPoint(x: size.width * 0.68, y: size.height * 0.88)
                    )
                    path.addLine(to: CGPoint(x: size.width, y: size.height))
                    path.addLine(to: CGPoint(x: 0, y: size.height))
                    path.closeSubpath()
                }
                .fill(Color(red: 0.17, green: 0.23, blue: 0.25))

                console(in: size)

                LinearGradient(
                    colors: [.clear, .black.opacity(0.78)],
                    startPoint: .center,
                    endPoint: .bottom
                )

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 5) {
                        if isPlaying {
                            EqualizerBars(
                                isPlaying: true,
                                tint: Color(red: 0.98, green: 0.36, blue: 0.27),
                                barCount: 5,
                                maxHeight: 11
                            )
                        } else {
                            Circle()
                                .fill(.white.opacity(0.65))
                                .frame(width: 6, height: 6)
                        }
                        Text(isPlaying ? "İNDİ SƏSLƏNİR" : (trackNumber == "--" ? "FAYL SEÇİN" : "DAYANDIRILIB"))
                            .font(.system(size: 8, weight: .bold, design: .monospaced))
                            .tracking(1.2)
                        Spacer()
                        Text(trackNumber)
                            .font(.system(size: 8, weight: .bold, design: .monospaced))
                    }
                    Text(trackTitle)
                        .font(.system(size: 14, weight: .semibold, design: .monospaced))
                        .lineLimit(1)
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 13)
                .padding(.bottom, 11)
            }
            .overlay(alignment: .topLeading) {
                Text("ORBITAL FM")
                    .font(.system(size: 7, weight: .black, design: .monospaced))
                    .tracking(1.7)
                    .foregroundStyle(.white.opacity(0.8))
                    .padding(12)
            }
            .overlay {
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [.white.opacity(0.035), .clear, .black.opacity(0.08)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .allowsHitTesting(false)
            }
        }
    }

    private func starField(in size: CGSize) -> some View {
        Canvas { context, canvasSize in
            for index in 0..<34 {
                let x = CGFloat(
                    Double(index * 47 + 19).truncatingRemainder(dividingBy: Double(canvasSize.width))
                )
                let y = CGFloat(
                    Double(index * 29 + 11).truncatingRemainder(dividingBy: Double(canvasSize.height * 0.57))
                )
                let diameter: CGFloat = index.isMultiple(of: 5) ? 2 : 1
                let point = CGRect(x: x, y: y, width: diameter, height: diameter)
                context.fill(Path(ellipseIn: point), with: .color(.white.opacity(0.72)))
            }
        }
        .frame(width: size.width, height: size.height)
    }

    private func console(in size: CGSize) -> some View {
        VStack(spacing: 5) {
            HStack(spacing: 4) {
                ForEach(0..<12, id: \.self) { index in
                    RoundedRectangle(cornerRadius: 1)
                        .fill(index.isMultiple(of: 3) ? Color(red: 0.82, green: 0.48, blue: 0.33) : .white.opacity(0.5))
                        .frame(height: index.isMultiple(of: 4) ? 5 : 3)
                }
            }
            RoundedRectangle(cornerRadius: 2)
                .fill(Color(red: 0.11, green: 0.16, blue: 0.18))
                .frame(height: size.height * 0.075)
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(.white.opacity(0.16))
                        .frame(height: 1)
                }
        }
        .padding(.horizontal, size.width * 0.08)
        .position(x: size.width / 2, y: size.height * 0.79)
    }
}

#Preview {
    ContentView()
}
