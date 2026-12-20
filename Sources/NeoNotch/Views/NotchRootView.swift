import SwiftUI

struct NotchRootView: View {
    @ObservedObject var state: AppState

    private var usesNotchDock: Bool {
        DisplayDetector.usesNotchDockStyle(for: state.displayProfile, mode: state.settings.displayMode)
    }

    var body: some View {
        VStack(spacing: 0) {
            if state.isExpanded {
                expandedIsland
                    .transition(.scale(scale: 0.88, anchor: .top).combined(with: .opacity))
            } else {
                collapsedPill
                    .transition(.opacity)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .animation(.spring(response: 0.34, dampingFraction: 0.82), value: state.isExpanded)
    }

    // MARK: - Collapsed Pill

    private var collapsedPill: some View {
        let shape = usesNotchDock
            ? UnevenRoundedRectangle(
                topLeadingRadius: 0,
                bottomLeadingRadius: 16,
                bottomTrailingRadius: 16,
                topTrailingRadius: 0,
                style: .continuous
            )
            : UnevenRoundedRectangle(
                topLeadingRadius: 18,
                bottomLeadingRadius: 18,
                bottomTrailingRadius: 18,
                topTrailingRadius: 18,
                style: .continuous
            )

        return HStack(spacing: 10) {
            // Left activity indicator (live equalizer or alarm/timer icon)
            if state.alarms.isTimerRunning || state.alarms.timerRemainingSeconds > 0 {
                HStack(spacing: 4) {
                    Image(systemName: "timer")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.orange)
                    Text(state.alarms.formattedTimerRemaining)
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(.orange)
                }
            } else if state.music.currentTrack.isPlaying {
                MiniEqualizerView(isAnimating: true)
            } else {
                Image(systemName: "sparkles")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.65))
            }

            Spacer(minLength: 6)

            // Center title/clock
            if state.settings.showClockInPill {
                Text(shortClockString(state.currentTime))
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.95))
            }

            Spacer(minLength: 6)

            // Right status indicator
            if state.settings.showBatteryInPill, let pct = state.system.batteryPercent {
                HStack(spacing: 3) {
                    Image(systemName: state.system.isCharging ? "bolt.fill" : batterySymbol(for: pct))
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(state.system.isCharging ? .green : (pct <= 20 ? .red : .white.opacity(0.85)))
                    Text("\(pct)%")
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(0.82))
                }
            } else if state.alarms.nextUpcomingAlarm() != nil {
                Image(systemName: "alarm.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(.yellow.opacity(0.9))
            }
        }
        .padding(.horizontal, 14)
        .frame(
            width: CGFloat(max(state.settings.collapsedPillWidth, Double(state.displayProfile.notchWidth))),
            height: usesNotchDock ? max(state.displayProfile.notchHeight, 32) : 34
        )
        .background(
            shape
                .fill(Color.black.opacity(0.92))
                .overlay(
                    shape
                        .stroke(Color.white.opacity(0.14), lineWidth: 1)
                )
        )
        .shadow(color: .black.opacity(0.42), radius: 10, x: 0, y: 4)
        .onTapGesture {
            state.setExpanded(true)
        }
    }

    // MARK: - Expanded Dynamic Island

    private var expandedIsland: some View {
        let shape = usesNotchDock
            ? UnevenRoundedRectangle(
                topLeadingRadius: 0,
                bottomLeadingRadius: 26,
                bottomTrailingRadius: 26,
                topTrailingRadius: 0,
                style: .continuous
            )
            : UnevenRoundedRectangle(
                topLeadingRadius: 26,
                bottomLeadingRadius: 26,
                bottomTrailingRadius: 26,
                topTrailingRadius: 26,
                style: .continuous
            )

        return VStack(spacing: 12) {
            headerBar
            activeTabContent
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(.horizontal, 18)
        .padding(.top, usesNotchDock ? max(state.displayProfile.notchHeight, 14) : 14)
        .padding(.bottom, 16)
        .frame(width: 460, height: 324)
        .background(
            ZStack {
                shape.fill(Color.black.opacity(0.90))
                shape.fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.08), Color.clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            }
            .overlay(
                shape.stroke(Color.white.opacity(0.16), lineWidth: 1)
            )
        )
        .shadow(color: .black.opacity(0.55), radius: 24, x: 0, y: 12)
    }

    private var headerBar: some View {
        HStack(spacing: 8) {
            // Segmented tab selector
            HStack(spacing: 4) {
                ForEach(NotchTab.allCases) { tab in
                    Button {
                        state.selectedTab = tab
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: tab.symbol)
                                .font(.system(size: 11, weight: .semibold))
                            if state.selectedTab == tab {
                                Text(tab.title)
                                    .font(.system(size: 11, weight: .semibold))
                            }
                        }
                        .foregroundStyle(state.selectedTab == tab ? .black : .white.opacity(0.76))
                        .padding(.horizontal, state.selectedTab == tab ? 10 : 8)
                        .padding(.vertical, 6)
                        .background(
                            Capsule(style: .continuous)
                                .fill(state.selectedTab == tab ? Color.white : Color.white.opacity(0.08))
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            Spacer()

            // Quick StandBy Lock button
            Button {
                state.setStandBy(true)
            } label: {
                Image(systemName: "lock.display")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(Color.white.opacity(0.10)))
            }
            .buttonStyle(.plain)
            .help("StandBy Lock Display (⌃⌥L)")

            // Collapse button
            Button {
                state.setExpanded(false)
            } label: {
                Image(systemName: "chevron.up")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white.opacity(0.75))
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(Color.white.opacity(0.10)))
            }
            .buttonStyle(.plain)
            .help("Collapse (⌃⌥N)")
        }
    }

    @ViewBuilder
    private var activeTabContent: some View {
        switch state.selectedTab {
        case .music:
            MusicTabView(music: state.music)
        case .notes:
            NotesTabView(state: state)
        case .alarms:
            AlarmsTabView(manager: state.alarms)
        case .controls:
            ControlsTabView(state: state)
        case .settings:
            SettingsTabView(state: state)
        }
    }

    private func shortClockString(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "h:mm"
        return f.string(from: date)
    }

    private func batterySymbol(for percent: Int) -> String {
        switch percent {
        case 85...100: return "battery.100"
        case 60..<85: return "battery.75"
        case 35..<60: return "battery.50"
        case 15..<35: return "battery.25"
        default: return "battery.0"
        }
    }
}

struct MiniEqualizerView: View {
    let isAnimating: Bool
    @State private var pulse = false

    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<4, id: \.self) { index in
                Capsule()
                    .fill(Color.green)
                    .frame(width: 2.5, height: isAnimating ? (pulse ? heightsA[index] : heightsB[index]) : 4)
                    .animation(
                        isAnimating
                            ? .easeInOut(duration: 0.45 + Double(index) * 0.08).repeatForever(autoreverses: true)
                            : .default,
                        value: pulse
                    )
            }
        }
        .onAppear { pulse = true }
    }

    private let heightsA: [CGFloat] = [13, 6, 14, 8]
    private let heightsB: [CGFloat] = [5, 14, 7, 13]
}
