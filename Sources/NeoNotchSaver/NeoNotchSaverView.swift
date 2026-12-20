import AppKit
import Foundation
import ScreenSaver
import SwiftUI

struct SaverSharedState: Codable {
    var updatedAt: Date?
    var deviceLabel: String?
    var trackTitle: String?
    var trackArtist: String?
    var isPlaying: Bool?
    var trackProgress: Double?
    var nextAlarmTime: String?
    var nextAlarmLabel: String?
    var pinnedNoteTitle: String?
    var pinnedNoteBody: String?
    var activeTimerRemaining: Int?
    var activeTimerLabel: String?
    var batteryPercent: Int?
    var isCharging: Bool?
    var showNotes: Bool?
    var showMusic: Bool?

    static func load() -> SaverSharedState? {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support")
        let url = appSupport.appendingPathComponent("NeoNotch/shared_state.json")
        guard let data = try? Data(contentsOf: url) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(SaverSharedState.self, from: data)
    }
}

final class SaverViewModel: ObservableObject {
    @Published var now = Date()
    @Published var state: SaverSharedState? = SaverSharedState.load()

    func refresh() {
        now = Date()
        state = SaverSharedState.load()
    }
}

struct NeoNotchSaverRootView: View {
    @ObservedObject var viewModel: SaverViewModel
    let isPreview: Bool

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.03, green: 0.04, blue: 0.08), Color.black],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: isPreview ? 10 : 28) {
                if let battery = viewModel.state?.batteryPercent {
                    HStack {
                        Spacer()
                        Label(
                            "\(battery)%",
                            systemImage: (viewModel.state?.isCharging == true) ? "bolt.fill" : "battery.75"
                        )
                        .font(.system(size: isPreview ? 10 : 14, weight: .semibold))
                        .foregroundStyle((viewModel.state?.isCharging == true) ? .green : .white.opacity(0.75))
                        .padding(.horizontal, isPreview ? 8 : 14)
                        .padding(.vertical, isPreview ? 4 : 7)
                        .background(Capsule().fill(Color.white.opacity(0.09)))
                    }
                    .padding(.horizontal, isPreview ? 16 : 44)
                    .padding(.top, isPreview ? 12 : 34)
                }

                Spacer()

                VStack(spacing: isPreview ? 2 : 8) {
                    Text(timeString(viewModel.now))
                        .font(.system(size: isPreview ? 40 : 124, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                    Text(dateString(viewModel.now))
                        .font(.system(size: isPreview ? 10 : 22, weight: .medium))
                        .foregroundStyle(.white.opacity(0.62))
                }

                if !isPreview {
                    HStack(spacing: 22) {
                        if viewModel.state?.showMusic ?? true {
                            card(title: "NOW PLAYING", symbol: "music.note") {
                                Text(viewModel.state?.trackTitle ?? "Nothing Playing")
                                    .font(.system(size: 19, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                Text(viewModel.state?.trackArtist ?? "Open Music or Spotify")
                                    .font(.system(size: 14))
                                    .foregroundStyle(.white.opacity(0.68))
                                    .lineLimit(1)
                                ProgressView(value: viewModel.state?.trackProgress ?? 0)
                                    .tint(.white)
                                    .padding(.top, 8)
                            }
                        }

                        card(title: "ALARM & TIMER", symbol: "alarm.fill") {
                            if let remaining = viewModel.state?.activeTimerRemaining, remaining > 0 {
                                Text(formatTimer(remaining))
                                    .font(.system(size: 32, weight: .bold, design: .monospaced))
                                    .foregroundStyle(.orange)
                                Text(viewModel.state?.activeTimerLabel ?? "Timer")
                                    .font(.system(size: 14))
                                    .foregroundStyle(.white.opacity(0.7))
                            } else if let nextTime = viewModel.state?.nextAlarmTime {
                                Text(nextTime)
                                    .font(.system(size: 32, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                                Text(viewModel.state?.nextAlarmLabel ?? "Upcoming Alarm")
                                    .font(.system(size: 14))
                                    .foregroundStyle(.white.opacity(0.7))
                            } else {
                                Text("No Active Alarms")
                                    .font(.system(size: 19, weight: .semibold))
                                    .foregroundStyle(.white.opacity(0.75))
                            }
                        }

                        if (viewModel.state?.showNotes ?? true),
                           let noteTitle = viewModel.state?.pinnedNoteTitle,
                           !noteTitle.isEmpty {
                            card(title: "PINNED NOTE", symbol: "pin.fill") {
                                Text(noteTitle)
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(.yellow)
                                    .lineLimit(1)
                                Text(viewModel.state?.pinnedNoteBody ?? "")
                                    .font(.system(size: 14))
                                    .foregroundStyle(.white.opacity(0.8))
                                    .lineLimit(4)
                            }
                        }
                    }
                    .padding(.horizontal, 48)
                }

                Spacer()
            }
        }
    }

    private func card<Content: View>(
        title: String,
        symbol: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                Text(title)
            }
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(.white.opacity(0.5))
            content()
            Spacer(minLength: 0)
        }
        .padding(22)
        .frame(maxWidth: .infinity, minHeight: 165, maxHeight: 165, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.white.opacity(0.08))
                .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Color.white.opacity(0.14), lineWidth: 1))
        )
    }

    private func timeString(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "h:mm"
        return f.string(from: date)
    }

    private func dateString(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "EEEE, d MMMM"
        return f.string(from: date)
    }

    private func formatTimer(_ secs: Int) -> String {
        String(format: "%02d:%02d", secs / 60, secs % 60)
    }
}

@objc(NeoNotchSaverView)
final class NeoNotchSaverView: ScreenSaverView {
    private let viewModel = SaverViewModel()
    private var hostingView: NSHostingView<NeoNotchSaverRootView>?

    override init?(frame: NSRect, isPreview: Bool) {
        super.init(frame: frame, isPreview: isPreview)
        self.animationTimeInterval = 1.0

        let rootView = NeoNotchSaverRootView(viewModel: viewModel, isPreview: isPreview)
        let host = NSHostingView(rootView: rootView)
        host.frame = bounds
        host.autoresizingMask = [.width, .height]
        addSubview(host)
        self.hostingView = host
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func animateOneFrame() {
        super.animateOneFrame()
        viewModel.refresh()
    }
}
