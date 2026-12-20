import SwiftUI

struct AlarmsTabView: View {
    @ObservedObject var manager: AlarmTimerManager
    @State private var showAddAlarm = false
    @State private var selectedTime = Date().addingTimeInterval(3600)
    @State private var alarmLabel = ""
    @State private var repeatWeekdays: Set<Int> = []

    var body: some View {
        VStack(spacing: 10) {
            if let ringing = manager.ringingAlarm {
                ringingBanner(title: ringing.label, subtitle: ringing.formattedTime)
            } else if manager.timerFinishedBanner {
                ringingBanner(title: "\(manager.timerLabel) Done", subtitle: "Tap Dismiss to stop alert")
            }

            // Active / Quick Timer strip
            timerStrip

            Divider().overlay(Color.white.opacity(0.1))

            HStack {
                Text("Alarms")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer()
                Button {
                    showAddAlarm.toggle()
                } label: {
                    Label(showAddAlarm ? "Cancel" : "Add Alarm", systemImage: showAddAlarm ? "xmark" : "plus")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.white))
                }
                .buttonStyle(.plain)
            }

            if showAddAlarm {
                addAlarmForm
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(spacing: 6) {
                        ForEach(manager.alarms) { alarm in
                            alarmRow(alarm)
                        }
                    }
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.06))
        )
    }

    private func ringingBanner(title: String, subtitle: String) -> some View {
        HStack {
            Image(systemName: "bell.and.waves.left.and.right.fill")
                .foregroundStyle(.orange)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white)
                Text(subtitle)
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.75))
            }
            Spacer()
            Button("Snooze 5m") {
                manager.snoozeRingingAlarm(minutes: 5)
            }
            .buttonStyle(.bordered)
            .controlSize(.mini)
            Button("Dismiss") {
                manager.dismissRingingAlarm()
            }
            .buttonStyle(.borderedProminent)
            .tint(.orange)
            .controlSize(.mini)
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.orange.opacity(0.22)))
    }

    private var timerStrip: some View {
        HStack(spacing: 8) {
            Image(systemName: "timer")
                .foregroundStyle(.orange)
            if manager.timerRemainingSeconds > 0 {
                Text(manager.formattedTimerRemaining)
                    .font(.system(size: 16, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white)
                Text(manager.timerLabel)
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.6))
                Spacer()
                Button(manager.isTimerRunning ? "Pause" : "Resume") {
                    manager.toggleTimerPause()
                }
                .buttonStyle(.bordered)
                .controlSize(.mini)
                Button("Reset") {
                    manager.resetTimer()
                }
                .buttonStyle(.plain)
                .font(.system(size: 11))
                .foregroundStyle(.red.opacity(0.85))
            } else {
                Text("Timer:")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.8))
                ForEach([5, 15, 25], id: \.self) { mins in
                    Button("\(mins)m") {
                        manager.startTimer(minutes: mins, label: mins == 25 ? "Pomodoro" : "\(mins)m Timer")
                    }
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.orange.opacity(0.30)))
                    .buttonStyle(.plain)
                }
                Spacer()
            }
        }
    }

    private var addAlarmForm: some View {
        VStack(spacing: 8) {
            HStack {
                DatePicker("", selection: $selectedTime, displayedComponents: .hourAndMinute)
                    .labelsHidden()
                    .colorScheme(.dark)
                TextField("Label (e.g. Stand-up)", text: $alarmLabel)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12))
                    .foregroundStyle(.white)
                    .padding(6)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.08)))
            }

            HStack(spacing: 5) {
                let days = [(1, "S"), (2, "M"), (3, "T"), (4, "W"), (5, "T"), (6, "F"), (7, "S")]
                ForEach(days, id: \.0) { day in
                    let active = repeatWeekdays.contains(day.0)
                    Button(day.1) {
                        if active {
                            repeatWeekdays.remove(day.0)
                        } else {
                            repeatWeekdays.insert(day.0)
                        }
                    }
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(active ? .black : .white.opacity(0.75))
                    .frame(width: 24, height: 24)
                    .background(Circle().fill(active ? Color.white : Color.white.opacity(0.1)))
                    .buttonStyle(.plain)
                }
                Spacer()
                Button("Save Alarm") {
                    let comps = Calendar.current.dateComponents([.hour, .minute], from: selectedTime)
                    let alarm = NotchAlarm(
                        hour: comps.hour ?? 8,
                        minute: comps.minute ?? 0,
                        label: alarmLabel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Alarm" : alarmLabel,
                        isEnabled: true,
                        repeatWeekdays: Array(repeatWeekdays).sorted()
                    )
                    manager.addAlarm(alarm)
                    alarmLabel = ""
                    repeatWeekdays = []
                    showAddAlarm = false
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.05)))
    }

    private func alarmRow(_ alarm: NotchAlarm) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(alarm.formattedTime)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(alarm.isEnabled ? .white : .white.opacity(0.45))
                Text("\(alarm.label) • \(alarm.repeatSummary)")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.55))
                    .lineLimit(1)
            }
            Spacer()
            Toggle("", isOn: Binding(
                get: { alarm.isEnabled },
                set: { _ in manager.toggleAlarm(id: alarm.id) }
            ))
            .toggleStyle(.switch)
            .controlSize(.mini)
            .labelsHidden()

            Button {
                manager.deleteAlarm(id: alarm.id)
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 11))
                    .foregroundStyle(.red.opacity(0.75))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.05)))
    }
}
