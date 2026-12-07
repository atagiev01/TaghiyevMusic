import Combine
import SwiftUI

private struct Track {
    let title: String
    let artist: String
    let duration: TimeInterval
    let number: String
}

private let tracks = [
    Track(title: "After Static", artist: "Luna Assembly", duration: 224, number: "01"),
    Track(title: "Soft Return", artist: "Mira Sol", duration: 198, number: "02"),
    Track(title: "Night Transit", artist: "The Slow Signals", duration: 246, number: "03")
]

struct ContentView: View {
    @State private var trackIndex = 0
    @State private var isPlaying = false
    @State private var isShuffling = false
    @State private var isRepeating = false
    @State private var isFavorite = false
    @State private var elapsed: TimeInterval = 83

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    private var currentTrack: Track { tracks[trackIndex] }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color(red: 0.94, green: 0.92, blue: 0.87)
                    .ignoresSafeArea()

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 22) {
                        header

                        PlayerDevice(
                            track: currentTrack,
                            isPlaying: isPlaying,
                            onPrevious: previousTrack,
                            onPlayPause: { isPlaying.toggle() },
                            onNext: nextTrack
                        )
                        .frame(maxWidth: 430)

                        playbackDetails
                            .frame(maxWidth: 430)

                        footer
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 22)
                    .padding(.top, 8)
                    .padding(.bottom, max(geometry.safeAreaInsets.bottom, 14))
                }
            }
        }
        .preferredColorScheme(.light)
        .onReceive(timer) { _ in
            guard isPlaying else { return }
            if elapsed + 1 >= currentTrack.duration {
                if isRepeating {
                    elapsed = 0
                } else {
                    nextTrack()
                }
            } else {
                elapsed += 1
            }
        }
    }

    private var header: some View {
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
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            HStack(spacing: 6) {
                Circle()
                    .fill(Color(red: 0.31, green: 0.47, blue: 0.37))
                    .frame(width: 6, height: 6)
                Text("SIDE A")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .tracking(1.2)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 8)
            .background(.white.opacity(0.7), in: Capsule())
        }
        .foregroundStyle(Color(red: 0.13, green: 0.14, blue: 0.13))
        .padding(.bottom, 2)
    }

    private var playbackDetails: some View {
        VStack(spacing: 13) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("İNDİ SƏSLƏNİR")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .tracking(1.7)
                        .foregroundStyle(Color(red: 0.61, green: 0.37, blue: 0.27))
                    Text(currentTrack.title)
                        .font(.system(size: 23, weight: .bold, design: .rounded))
                        .foregroundStyle(Color(red: 0.13, green: 0.14, blue: 0.13))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Text(currentTrack.artist)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 10)

                Button {
                    isFavorite.toggle()
                } label: {
                    Image(systemName: isFavorite ? "heart.fill" : "heart")
                        .font(.system(size: 19, weight: .medium))
                        .foregroundStyle(isFavorite ? Color.red : Color.gray.opacity(0.8))
                        .frame(width: 44, height: 44)
                        .background(.white.opacity(0.72), in: Circle())
                }
                .accessibilityLabel(isFavorite ? "Seçilmişlərdən sil" : "Seçilmişlərə əlavə et")
            }

            VStack(spacing: 5) {
                Slider(value: $elapsed, in: 0...currentTrack.duration)
                    .tint(Color(red: 0.78, green: 0.31, blue: 0.20))

                HStack {
                    Text(timeString(elapsed))
                    Spacer()
                    Text("-\(timeString(currentTrack.duration - elapsed))")
                }
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 5)
    }

    private var footer: some View {
        HStack {
            modeButton(
                symbol: "shuffle",
                title: "Qarışdır",
                isActive: isShuffling
            ) {
                isShuffling.toggle()
            }

            Spacer()

            HStack(spacing: 5) {
                Image(systemName: "headphones")
                    .font(.system(size: 12, weight: .medium))
                Text("STEREO")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .tracking(1)
            }
            .foregroundStyle(Color(red: 0.42, green: 0.43, blue: 0.40))

            Spacer()

            modeButton(
                symbol: "repeat",
                title: "Təkrar",
                isActive: isRepeating
            ) {
                isRepeating.toggle()
            }
        }
        .frame(maxWidth: 430)
        .padding(.top, 1)
    }

    private func modeButton(
        symbol: String,
        title: String,
        isActive: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.system(size: 13, weight: .semibold))
                Text(title)
                    .font(.system(size: 10, weight: .semibold))
            }
            .foregroundStyle(isActive ? Color(red: 0.72, green: 0.29, blue: 0.19) : .secondary)
            .padding(.vertical, 8)
        }
    }

    private func previousTrack() {
        trackIndex = (trackIndex - 1 + tracks.count) % tracks.count
        elapsed = 0
    }

    private func nextTrack() {
        if isShuffling {
            var nextIndex = trackIndex
            while nextIndex == trackIndex {
                nextIndex = Int.random(in: tracks.indices)
            }
            trackIndex = nextIndex
        } else {
            trackIndex = (trackIndex + 1) % tracks.count
        }
        elapsed = 0
    }

    private func timeString(_ seconds: TimeInterval) -> String {
        let value = max(0, Int(seconds))
        return "\(value / 60):\(String(format: "%02d", value % 60))"
    }
}

private struct PlayerDevice: View {
    let track: Track
    let isPlaying: Bool
    let onPrevious: () -> Void
    let onPlayPause: () -> Void
    let onNext: () -> Void

    var body: some View {
        VStack(spacing: 13) {
            RetroArtwork(track: track, isPlaying: isPlaying)
                .aspectRatio(1.36, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 17, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 17, style: .continuous)
                        .stroke(.white.opacity(0.15), lineWidth: 1)
                }

            speakerGrille
                .frame(height: 17)
                .padding(.horizontal, 25)

            HStack(spacing: 4) {
                controlButton(symbol: "backward.end.fill", label: "Əvvəlki mahnı", action: onPrevious)
                controlButton(
                    symbol: isPlaying ? "pause.fill" : "play.fill",
                    label: isPlaying ? "Dayandır" : "Səsləndir",
                    isMain: true,
                    action: onPlayPause
                )
                controlButton(symbol: "forward.end.fill", label: "Növbəti mahnı", action: onNext)
            }
            .frame(height: 69)
            .background(Color.black.opacity(0.72), in: RoundedRectangle(cornerRadius: 17))
            .overlay {
                RoundedRectangle(cornerRadius: 17)
                    .stroke(.black.opacity(0.9), lineWidth: 1)
            }
        }
        .padding(13)
        .background {
            RoundedRectangle(cornerRadius: 31, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.20, green: 0.20, blue: 0.20),
                            Color(red: 0.08, green: 0.08, blue: 0.08),
                            Color(red: 0.15, green: 0.15, blue: 0.15)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 31, style: .continuous)
                        .stroke(.white.opacity(0.22), lineWidth: 1)
                }
                .shadow(color: .black.opacity(0.24), radius: 25, x: 0, y: 17)
        }
    }

    private var speakerGrille: some View {
        Canvas { context, size in
            let columns = max(1, Int(size.width / 8))
            for row in 0..<2 {
                for column in 0..<columns {
                    let point = CGRect(
                        x: CGFloat(column) * (size.width / CGFloat(columns)),
                        y: CGFloat(row) * 7 + 4,
                        width: 3,
                        height: 3
                    )
                    context.fill(Path(ellipseIn: point), with: .color(.black.opacity(0.8)))
                    context.stroke(
                        Path(ellipseIn: point),
                        with: .color(.white.opacity(0.08)),
                        lineWidth: 0.5
                    )
                }
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityHidden(true)
    }

    private func controlButton(
        symbol: String,
        label: String,
        isMain: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: isMain ? 23 : 19, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background {
                    LinearGradient(
                        colors: [
                            Color.white.opacity(isMain ? 0.09 : 0.055),
                            Color.black.opacity(0.06)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

private struct RetroArtwork: View {
    let track: Track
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
                        Circle()
                            .fill(isPlaying ? Color(red: 0.9, green: 0.28, blue: 0.2) : .white.opacity(0.65))
                            .frame(width: 6, height: 6)
                        Text(isPlaying ? "İNDİ SƏSLƏNİR" : "DAYANDIRILIB")
                            .font(.system(size: 8, weight: .bold, design: .monospaced))
                            .tracking(1.2)
                        Spacer()
                        Text(track.number)
                            .font(.system(size: 8, weight: .bold, design: .monospaced))
                    }
                    Text(track.title)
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
