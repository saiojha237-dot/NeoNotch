import SwiftUI

struct SettingsTabView: View {
    @ObservedObject var state: AppState

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 10) {
                Group {
                    HStack {
                        Text("Notch Style")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white)
                        Spacer()
                        Picker("", selection: $state.settings.displayMode) {
                            ForEach(NotchDisplayMode.allCases) { mode in
                                Text(mode.title).tag(mode)
                            }
                        }
                        .labelsHidden()
                        .frame(width: 195)
                    }

                    HStack {
                        Text("Notchless Position")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white)
                        Spacer()
                        Picker("", selection: $state.settings.verticalPlacement) {
                            ForEach(NotchVerticalPlacement.allCases) { pos in
                                Text(pos.title).tag(pos)
                            }
                        }
                        .labelsHidden()
                        .frame(width: 195)
                    }

                    HStack {
                        Text("Music Source")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white)
                        Spacer()
                        Picker("", selection: $state.settings.preferredMusicSource) {
                            ForEach(MusicSource.allCases) { src in
                                Text(src.label).tag(src)
                            }
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 195)
                    }
                }

                Divider().overlay(Color.white.opacity(0.1))

                HStack {
                    Text("Pill Width")
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.85))
                    Slider(value: $state.settings.collapsedPillWidth, in: 180...300, step: 4)
                        .tint(.white)
                    Text("\(Int(state.settings.collapsedPillWidth))pt")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.65))
                        .frame(width: 40, alignment: .trailing)
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    toggleRow("Hover to Expand", isOn: $state.settings.hoverToExpand)
                    toggleRow("Clock in Pill", isOn: $state.settings.showClockInPill)
                    toggleRow("Battery in Pill", isOn: $state.settings.showBatteryInPill)
                    toggleRow("Follow Cursor", isOn: $state.settings.followActiveScreen)
                    toggleRow("Lock Notes", isOn: $state.settings.showNotesOnLockScreen)
                    toggleRow("Lock Music", isOn: $state.settings.showMusicOnLockScreen)
                    toggleRow("Launch at Login", isOn: $state.settings.launchAtLogin)
                }

                Divider().overlay(Color.white.opacity(0.1))

                Text("Tip: On macOS, true Lock Screen blocks third-party overlays. Use StandBy (⌃⌥L) or install NeoNotchSaver.saver in System Settings → Screen Saver.")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.55))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.06))
        )
    }

    private func toggleRow(_ title: String, isOn: Binding<Bool>) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.85))
            Spacer()
            Toggle("", isOn: isOn)
                .toggleStyle(.switch)
                .controlSize(.mini)
                .labelsHidden()
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.05)))
    }
}
