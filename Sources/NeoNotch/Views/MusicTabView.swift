import SwiftUI

struct MusicTabView: View {
    @ObservedObject var music: MusicController

    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 14) {
                artworkView

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(music.currentTrack.sourceName == "None" ? "READY" : music.currentTrack.sourceName.uppercased())
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white.opacity(0.6))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(Color.white.opacity(0.10)))
                        Spacer()
                        Button {
                            music.openActivePlayer()
                        } label: {
                            Image(systemName: "arrow.up.right.square")
                                .font(.system(size: 12))
                                .foregroundStyle(.white.opacity(0.65))
                        }
                        .buttonStyle(.plain)
                    }

                    Text(music.currentTrack.title)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)

                    Text(music.currentTrack.artist)
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.72))
                        .lineLimit(1)

                    if !music.currentTrack.album.isEmpty {
                        Text(music.currentTrack.album)
                            .font(.system(size: 11))
                            .foregroundStyle(.white.opacity(0.45))
                            .lineLimit(1)
                    }
                }
            }

            // Progress scrubber
            VStack(spacing: 5) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.14))
                            .frame(height: 5)
                        Capsule()
                            .fill(Color.white)
                            .frame(width: max(0, geo.size.width * music.currentTrack.progress), height: 5)
                    }
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onEnded { value in
                                let ratio = value.location.x / max(geo.size.width, 1)
                                music.seek(to: ratio)
                            }
                    )
                }
                .frame(height: 8)

                HStack {
                    Text(formatTime(music.currentTrack.position))
                    Spacer()
                    Text(formatTime(music.currentTrack.duration))
                }
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(.white.opacity(0.55))
            }

            // Transport controls
            HStack(spacing: 28) {
                Button {
                    music.previousTrack()
                } label: {
                    Image(systemName: "backward.fill")
                        .font(.system(size: 18))
                        .foregroundStyle(.white.opacity(0.9))
                }
                .buttonStyle(.plain)

                Button {
                    music.togglePlayPause()
                } label: {
                    Image(systemName: music.currentTrack.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 46))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)

                Button {
                    music.nextTrack()
                } label: {
                    Image(systemName: "forward.fill")
                        .font(.system(size: 18))
                        .foregroundStyle(.white.opacity(0.9))
                }
                .buttonStyle(.plain)
            }

            if let note = music.statusNote {
                Text(note)
                    .font(.system(size: 10))
                    .foregroundStyle(.yellow.opacity(0.9))
                    .lineLimit(1)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.06))
        )
    }

    private var artworkView: some View {
        Group {
            if let img = music.artworkImage {
                Image(nsImage: img)
                    .resizable()
                    .scaledToFill()
            } else {
                LinearGradient(
                    colors: [Color.purple.opacity(0.75), Color.blue.opacity(0.65)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .overlay(
                    Image(systemName: "music.note")
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.9))
                )
            }
        }
        .frame(width: 82, height: 82)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.white.opacity(0.15), lineWidth: 1)
        )
    }

    private func formatTime(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
