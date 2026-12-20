import AppKit
import Combine
import Foundation
import UserNotifications

@MainActor
final class AlarmTimerManager: ObservableObject {
    @Published var alarms: [NotchAlarm] = []
    @Published var ringingAlarm: NotchAlarm?

    // Timer / Pomodoro
    @Published var timerLabel: String = "Focus Timer"
    @Published var timerTotalSeconds: Int = 25 * 60
    @Published var timerRemainingSeconds: Int = 0
    @Published var isTimerRunning: Bool = false
    @Published var timerFinishedBanner: Bool = false

    private var tickTimer: Timer?
    private var lastFiredKey: String?
    private var ringLoopTimer: Timer?
    var onStateChange: (() -> Void)?

    init() {
        alarms = PersistenceManager.shared.loadAlarms()
        requestNotificationAuthorization()
        startClockLoop()
    }

    deinit {
        tickTimer?.invalidate()
        ringLoopTimer?.invalidate()
    }

    func requestNotificationAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    private func startClockLoop() {
        tickTimer?.invalidate()
        tickTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.handleTick()
            }
        }
    }

    private func handleTick() {
        checkAlarms()
        tickCountdownTimer()
    }

    // MARK: - Alarms CRUD

    func addAlarm(_ alarm: NotchAlarm) {
        alarms.append(alarm)
        alarms.sort { ($0.hour, $0.minute) < ($1.hour, $1.minute) }
        saveAndReschedule()
    }

    func toggleAlarm(id: UUID) {
        guard let idx = alarms.firstIndex(where: { $0.id == id }) else { return }
        alarms[idx].isEnabled.toggle()
        saveAndReschedule()
    }

    func deleteAlarm(id: UUID) {
        alarms.removeAll { $0.id == id }
        saveAndReschedule()
    }

    func nextUpcomingAlarm(from now: Date = Date()) -> (alarm: NotchAlarm, date: Date)? {
        alarms
            .compactMap { alarm -> (NotchAlarm, Date)? in
                guard let fireDate = alarm.nextFireDate(from: now) else { return nil }
                return (alarm, fireDate)
            }
            .min(by: { $0.1 < $1.1 })
    }

    func dismissRingingAlarm() {
        ringLoopTimer?.invalidate()
        ringLoopTimer = nil
        ringingAlarm = nil
        timerFinishedBanner = false
    }

    func snoozeRingingAlarm(minutes: Int = 5) {
        let baseLabel = ringingAlarm?.label ?? "Snoozed Alarm"
        dismissRingingAlarm()
        let snoozeDate = Date().addingTimeInterval(TimeInterval(minutes * 60))
        let comps = Calendar.current.dateComponents([.hour, .minute], from: snoozeDate)
        let snoozed = NotchAlarm(
            hour: comps.hour ?? 8,
            minute: comps.minute ?? 0,
            label: "\(baseLabel) (Snooze)",
            isEnabled: true,
            repeatWeekdays: [],
            soundName: "Glass"
        )
        addAlarm(snoozed)
    }

    private func checkAlarms() {
        let now = Date()
        let cal = Calendar.current
        let hour = cal.component(.hour, from: now)
        let minute = cal.component(.minute, from: now)
        let second = cal.component(.second, from: now)
        let weekday = cal.component(.weekday, from: now)

        guard second == 0 else { return }

        for idx in alarms.indices {
            let alarm = alarms[idx]
            guard alarm.isEnabled, alarm.hour == hour, alarm.minute == minute else { continue }
            if !alarm.repeatWeekdays.isEmpty && !alarm.repeatWeekdays.contains(weekday) { continue }

            let dayOfYear = cal.ordinality(of: .day, in: .year, for: now) ?? 0
            let fireKey = "\(alarm.id.uuidString)-\(cal.component(.year, from: now))-\(dayOfYear)-\(hour)-\(minute)"
            guard lastFiredKey != fireKey else { continue }
            lastFiredKey = fireKey

            triggerAlarm(alarm)
            if alarm.repeatWeekdays.isEmpty {
                alarms[idx].isEnabled = false
                saveAndReschedule()
            }
        }
    }

    private func triggerAlarm(_ alarm: NotchAlarm) {
        ringingAlarm = alarm
        playSound(named: alarm.soundName)
        sendLockScreenNotification(
            id: "alarm-\(alarm.id.uuidString)-\(Int(Date().timeIntervalSince1970))",
            title: "Alarm — \(alarm.formattedTime)",
            body: alarm.label
        )
        ringLoopTimer?.invalidate()
        ringLoopTimer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.playSound(named: alarm.soundName)
            }
        }
        onStateChange?()
    }

    // MARK: - Countdown / Pomodoro Timer

    func startTimer(minutes: Int, label: String = "Focus Timer") {
        let clampedSeconds = max(10, minutes * 60)
        timerLabel = label
        timerTotalSeconds = clampedSeconds
        timerRemainingSeconds = clampedSeconds
        isTimerRunning = true
        timerFinishedBanner = false
        onStateChange?()
    }

    func toggleTimerPause() {
        guard timerRemainingSeconds > 0 else { return }
        isTimerRunning.toggle()
        onStateChange?()
    }

    func resetTimer() {
        isTimerRunning = false
        timerRemainingSeconds = 0
        timerFinishedBanner = false
        onStateChange?()
    }

    var timerProgress: Double {
        guard timerTotalSeconds > 0, timerRemainingSeconds > 0 else { return 0 }
        return 1.0 - (Double(timerRemainingSeconds) / Double(timerTotalSeconds))
    }

    var formattedTimerRemaining: String {
        let mins = timerRemainingSeconds / 60
        let secs = timerRemainingSeconds % 60
        return String(format: "%02d:%02d", mins, secs)
    }

    private func tickCountdownTimer() {
        guard isTimerRunning, timerRemainingSeconds > 0 else { return }
        timerRemainingSeconds -= 1
        if timerRemainingSeconds == 0 {
            isTimerRunning = false
            timerFinishedBanner = true
            playSound(named: "Hero")
            sendLockScreenNotification(
                id: "timer-\(Int(Date().timeIntervalSince1970))",
                title: "\(timerLabel) Complete",
                body: "Your notch countdown has finished."
            )
            onStateChange?()
        }
    }

    // MARK: - Persistence & Notifications

    private func saveAndReschedule() {
        PersistenceManager.shared.saveAlarms(alarms)
        scheduleNotifications()
        onStateChange?()
    }

    private func scheduleNotifications() {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()

        for alarm in alarms where alarm.isEnabled {
            let content = UNMutableNotificationContent()
            content.title = alarm.label
            content.body = "Scheduled for \(alarm.formattedTime)"
            content.sound = .default
            content.interruptionLevel = .timeSensitive

            if alarm.repeatWeekdays.isEmpty {
                var comps = DateComponents()
                comps.hour = alarm.hour
                comps.minute = alarm.minute
                let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                let req = UNNotificationRequest(identifier: "neonotch-\(alarm.id.uuidString)", content: content, trigger: trigger)
                center.add(req)
            } else {
                for weekday in alarm.repeatWeekdays {
                    var comps = DateComponents()
                    comps.weekday = weekday
                    comps.hour = alarm.hour
                    comps.minute = alarm.minute
                    let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
                    let req = UNNotificationRequest(identifier: "neonotch-\(alarm.id.uuidString)-\(weekday)", content: content, trigger: trigger)
                    center.add(req)
                }
            }
        }
    }

    private func sendLockScreenNotification(id: String, title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.interruptionLevel = .timeSensitive

        let request = UNNotificationRequest(identifier: id, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }

    private func playSound(named soundName: String) {
        if let sound = NSSound(named: NSSound.Name(soundName)) {
            sound.stop()
            sound.play()
        } else {
            NSSound.beep()
        }
    }
}
