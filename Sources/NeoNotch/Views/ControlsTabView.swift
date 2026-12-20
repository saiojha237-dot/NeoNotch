import SwiftUI

struct ControlsTabView: View {
    @ObservedObject var state: AppState

    var body: some View {
        VStack(spacing: 12) {
            // Volume slider card
            HStack(spacing: 10) {
                Button {
                    state.system.toggleMute()
                } label: {
                    Image(systemName: state.system.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(state.system.isMuted ? .red : .white)
                        .frame(width: 24)
                }
                .buttonStyle(.plain)

                Slider(
                    value: Binding(
                        get: { state.system.volume },
                        set: { state.system.setVolume($0) }
                    ),
                    in: 0...100
                )
                .tint(.white)

                Text("\(Int(state.system.volume))%")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.75))
                    .frame(width: 36, alignment: .trailing)
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.07)))

            // Action Grid
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                tileButton(
                    title: state.system.isDarkMode ? "Dark Mode" : "Light Mode",
                    symbol: state.system.isDarkMode ? "moon.fill" : "sun.max.fill",
                    tint: .indigo
                ) {
                    state.system.toggleDarkMode()
                }

                tileButton(
                    title: "StandBy",
                    symbol: "lock.display",
                    tint: .orange
                ) {
                    state.setStandBy(true)
                }

                tileButton(
                    title: "Lock Mac",
                    symbol: "lock.fill",
                    tint: .red
                ) {
                    state.exportSharedLockScreenState()
                    state.system.lockMacScreen()
                }

                tileButton(
                    title: "Screen Saver",
                    symbol: "sparkles.tv",
                    tint: .purple
                ) {
                    state.exportSharedLockScreenState()
                    state.system.startScreenSaver()
                }

                tileButton(
                    title: "Sound",
                    symbol: "hifispeaker.fill",
                    tint: .teal
                ) {
                    state.system.openSystemSettingsPane("Sound-Settings.extension")
                }

                tileButton(
                    title: "Display",
                    symbol: "display",
                    tint: .blue
                ) {
                    state.system.openSystemSettingsPane("Displays-Settings.extension")
                }
            }

            // Battery & Display Telemetry Footer
            HStack {
                if let pct = state.system.batteryPercent {
                    Label(
                        state.system.isCharging ? "\(pct)% Charging" : "\(pct)% Battery",
                        systemImage: state.system.isCharging ? "bolt.fill" : "battery.75"
                    )
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(state.system.isCharging ? .green : .white.opacity(0.78))
                } else {
                    Label("AC Power", systemImage: "powerplug.fill")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.white.opacity(0.78))
                }

                Spacer()

                Text(state.displayProfile.deviceLabel)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.62))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Color.white.opacity(0.08)))
            }
            .padding(.horizontal, 4)
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.06))
        )
    }

    private func tileButton(title: String, symbol: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(tint.opacity(0.85)))
                Text(title)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.white.opacity(0.9))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.07)))
        }
        .buttonStyle(.plain)
    }
}
