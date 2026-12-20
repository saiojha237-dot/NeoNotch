import SwiftUI

struct StandByOverlayView: View {
    @ObservedObject var state: AppState

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.04, green: 0.05, blue: 0.09), Color.black],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 28) {
                // Top bar
                HStack {
                    HStack(spacing: 8) {
                        Image(systemName: "capsule.tophalf.filled")
                            .foregroundStyle(.white.opacity(0.7))
                        Text("NeoNotch StandBy • \(state.displayProfile.deviceLabel)")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.white.opacity(0.7))
                    }

                    Spacer()

                    if let pct = state.system.batteryPercent {
                        Label("\(pct)%", systemImage: state.system.isCharging ? "bolt.fill" : "battery.75")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(state.system.isCharging ? .green : .white.opacity(0.85))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(Color.white.opacity(0.1)))
                    }

                    Button {
                        state.exportSharedLockScreenState()
                        state.setStandBy(false)
                        state.system.lockMacScreen()
                    } label: {
                        Label("System Lock", systemImage: "lock.fill")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(Color.red.opacity(0.75)))
                    }
                    .buttonStyle(.plain)

                    Button {
                        state.setStandBy(false)
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 30, height: 30)
                            .background(Circle().fill(Color.white.opacity(0.14)))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 40)
                .padding(.top, 28)

                Spacer()

                // Giant clock + date
                VStack(spacing: 8) {
                    Text(timeString(state.currentTime))
                        .font(.system(size: 112, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                    Text(dateString(state.currentTime))
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(.white.opacity(0.65))
                }

                // Dashboard Cards
                HStack(spacing: 20) {
                    // Music card
                    if state.settings.showMusicOnLockScreen {
                        standByCard(title: "NOW PLAYING", symbol: "music.note") {
                            VStack(alignment: .leading, spacing: 10) {
                                Text(state.music.currentTrack.title)
                                    .font(.system(size: 20, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                Text(state.music.currentTrack.artist)
                                    .font(.system(size: 14))
                                    .foregroundStyle(.white.opacity(0.68))
                                    .lineLimit(1)

                                ProgressView(value: state.music.currentTrack.progress)
                                    .tint(.white)

                                HStack(spacing: 22) {
                                    Button { state.music.previousTrack() } label: {
                                        Image(systemName: "backward.fill").font(.title3).foregroundStyle(.white)
                                    }.buttonStyle(.plain)
                                    Button { state.music.togglePlayPause() } label: {
                                        Image(systemName: state.music.currentTrack.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                                            .font(.system(size: 38))
                                            .foregroundStyle(.white)
                                    }.buttonStyle(.plain)
                                    Button { state.music.nextTrack() } label: {
                                        Image(systemName: "forward.fill").font(.title3).foregroundStyle(.white)
                                    }.buttonStyle(.plain)
                                }
                                .padding(.top, 4)
                            }
                        }
                    }

                    // Alarm / Timer card
                    standByCard(title: "ALARM & TIMER", symbol: "alarm.fill") {
                        VStack(alignment: .leading, spacing: 10) {
                            if state.alarms.timerRemainingSeconds > 0 {
                                Text(state.alarms.formattedTimerRemaining)
                                    .font(.system(size: 36, weight: .bold, design: .monospaced))
                                    .foregroundStyle(.orange)
                                Text(state.alarms.timerLabel)
                                    .font(.system(size: 13))
                                    .foregroundStyle(.white.opacity(0.7))
                            } else if let next = state.alarms.nextUpcomingAlarm() {
                                Text(next.alarm.formattedTime)
                                    .font(.system(size: 34, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                                Text(next.alarm.label)
                                    .font(.system(size: 14))
                                    .foregroundStyle(.white.opacity(0.7))
                                Text(next.alarm.repeatSummary)
                                    .font(.system(size: 12))
                                    .foregroundStyle(.orange.opacity(0.9))
                            } else {
                                Text("No Alarms")
                                    .font(.system(size: 22, weight: .semibold))
                                    .foregroundStyle(.white.opacity(0.8))
                                Text("Start a Pomodoro from the notch")
                                    .font(.system(size: 13))
                                    .foregroundStyle(.white.opacity(0.55))
                            }
                        }
                    }

                    // Pinned Note card
                    if state.settings.showNotesOnLockScreen {
                        standByCard(title: "PINNED NOTE", symbol: "pin.fill") {
                            if let note = state.pinnedNote {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(note.title)
                                        .font(.system(size: 18, weight: .semibold))
                                        .foregroundStyle(.yellow)
                                        .lineLimit(1)
                                    Text(note.body)
                                        .font(.system(size: 14))
                                        .foregroundStyle(.white.opacity(0.82))
                                        .lineLimit(4)
                                }
                            } else {
                                Text("Pin any note in NeoNotch to view it here.")
                                    .font(.system(size: 14))
                                    .foregroundStyle(.white.opacity(0.55))
                            }
                        }
                    }
                }
                .padding(.horizontal, 40)

                Spacer()

                Text("Press Esc to return to desktop • Control+Option+L toggles StandBy")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.42))
                    .padding(.bottom, 26)
            }
        }
    }

    private func standByCard<Content: View>(
        title: String,
        symbol: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.system(size: 11, weight: .bold))
                Text(title)
                    .font(.system(size: 11, weight: .bold))
            }
            .foregroundStyle(.white.opacity(0.55))

            content()
            Spacer(minLength: 0)
        }
        .padding(22)
        .frame(maxWidth: .infinity, minHeight: 190, maxHeight: 190, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color.white.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(Color.white.opacity(0.14), lineWidth: 1)
                )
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
}
