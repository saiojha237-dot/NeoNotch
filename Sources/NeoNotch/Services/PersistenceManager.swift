import Foundation

final class PersistenceManager {
    static let shared = PersistenceManager()

    let supportDirectory: URL
    private let notesURL: URL
    private let alarmsURL: URL
    private let settingsURL: URL
    let sharedStateURL: URL

    private let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        e.dateEncodingStrategy = .iso8601
        return e
    }()

    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    private init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support")
        self.supportDirectory = appSupport.appendingPathComponent("NeoNotch", isDirectory: true)
        self.notesURL = supportDirectory.appendingPathComponent("notes.json")
        self.alarmsURL = supportDirectory.appendingPathComponent("alarms.json")
        self.settingsURL = supportDirectory.appendingPathComponent("settings.json")
        self.sharedStateURL = supportDirectory.appendingPathComponent("shared_state.json")

        try? FileManager.default.createDirectory(at: supportDirectory, withIntermediateDirectories: true)
    }

    // MARK: - Notes

    func loadNotes() -> [QuickNote] {
        guard let data = try? Data(contentsOf: notesURL),
              let notes = try? decoder.decode([QuickNote].self, from: data) else {
            return [
                QuickNote(
                    title: "Daily Focus",
                    body: "Ship NeoNotch build on MacBook Neo and test on MacBook Air M1.",
                    isPinned: true,
                    accentHex: "#0A84FF"
                ),
                QuickNote(
                    title: "Quick Errands",
                    body: "Charge AirPods • Backup project • Evening walk at 6 PM",
                    isPinned: false,
                    accentHex: "#30D158"
                )
            ]
        }
        return notes
    }

    func saveNotes(_ notes: [QuickNote]) {
        guard let data = try? encoder.encode(notes) else { return }
        try? data.write(to: notesURL, options: .atomic)
    }

    // MARK: - Alarms

    func loadAlarms() -> [NotchAlarm] {
        guard let data = try? Data(contentsOf: alarmsURL),
              let alarms = try? decoder.decode([NotchAlarm].self, from: data) else {
            return [
                NotchAlarm(
                    hour: 7,
                    minute: 30,
                    label: "Morning Wake-Up",
                    isEnabled: true,
                    repeatWeekdays: [2, 3, 4, 5, 6],
                    soundName: "Glass"
                ),
                NotchAlarm(
                    hour: 16,
                    minute: 0,
                    label: "Stretch & Water",
                    isEnabled: false,
                    repeatWeekdays: [1, 2, 3, 4, 5, 6, 7],
                    soundName: "Ping"
                )
            ]
        }
        return alarms
    }

    func saveAlarms(_ alarms: [NotchAlarm]) {
        guard let data = try? encoder.encode(alarms) else { return }
        try? data.write(to: alarmsURL, options: .atomic)
    }

    // MARK: - Settings

    func loadSettings() -> NotchSettings {
        guard let data = try? Data(contentsOf: settingsURL),
              let settings = try? decoder.decode(NotchSettings.self, from: data) else {
            return NotchSettings()
        }
        return settings
    }

    func saveSettings(_ settings: NotchSettings) {
        guard let data = try? encoder.encode(settings) else { return }
        try? data.write(to: settingsURL, options: .atomic)
    }

    // MARK: - Shared Lock Screen / Screen Saver State

    func writeSharedState(_ state: SharedLockScreenState) {
        guard let data = try? encoder.encode(state) else { return }
        try? data.write(to: sharedStateURL, options: .atomic)
    }
}
