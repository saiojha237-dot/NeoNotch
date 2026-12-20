import Foundation
import SwiftUI

enum NotchTab: String, CaseIterable, Identifiable {
    case music
    case notes
    case alarms
    case controls
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .music: return "Music"
        case .notes: return "Notes"
        case .alarms: return "Alarms"
        case .controls: return "Controls"
        case .settings: return "Settings"
        }
    }

    var symbol: String {
        switch self {
        case .music: return "music.note"
        case .notes: return "note.text"
        case .alarms: return "alarm.fill"
        case .controls: return "slider.horizontal.3"
        case .settings: return "gearshape.fill"
        }
    }
}

enum MusicSource: String, Codable, CaseIterable, Identifiable {
    case auto
    case appleMusic
    case spotify

    var id: String { rawValue }

    var label: String {
        switch self {
        case .auto: return "Auto"
        case .appleMusic: return "Music"
        case .spotify: return "Spotify"
        }
    }
}

struct TrackInfo: Equatable, Codable {
    var title: String
    var artist: String
    var album: String
    var duration: TimeInterval
    var position: TimeInterval
    var isPlaying: Bool
    var sourceName: String
    var artworkURL: String?

    static let empty = TrackInfo(
        title: "Nothing Playing",
        artist: "Open Music or Spotify",
        album: "",
        duration: 0,
        position: 0,
        isPlaying: false,
        sourceName: "None",
        artworkURL: nil
    )

    var progress: Double {
        guard duration > 0 else { return 0 }
        return min(max(position / duration, 0), 1)
    }
}

struct QuickNote: Identifiable, Codable, Equatable {
    var id: UUID
    var title: String
    var body: String
    var isPinned: Bool
    var updatedAt: Date
    var accentHex: String

    init(
        id: UUID = UUID(),
        title: String,
        body: String,
        isPinned: Bool = false,
        updatedAt: Date = Date(),
        accentHex: String = "#0A84FF"
    ) {
        self.id = id
        self.title = title
        self.body = body
        self.isPinned = isPinned
        self.updatedAt = updatedAt
        self.accentHex = accentHex
    }
}

struct NotchAlarm: Identifiable, Codable, Equatable {
    var id: UUID
    var hour: Int
    var minute: Int
    var label: String
    var isEnabled: Bool
    /// 1 = Sunday ... 7 = Saturday (Calendar weekday values). Empty = one-shot.
    var repeatWeekdays: [Int]
    var soundName: String

    init(
        id: UUID = UUID(),
        hour: Int,
        minute: Int,
        label: String = "Alarm",
        isEnabled: Bool = true,
        repeatWeekdays: [Int] = [],
        soundName: String = "Glass"
    ) {
        self.id = id
        self.hour = hour
        self.minute = minute
        self.label = label
        self.isEnabled = isEnabled
        self.repeatWeekdays = repeatWeekdays
        self.soundName = soundName
    }

    var formattedTime: String {
        let comps = DateComponents(hour: hour, minute: minute)
        guard let date = Calendar.current.date(from: comps) else {
            return String(format: "%02d:%02d", hour, minute)
        }
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: date)
    }

    var repeatSummary: String {
        if repeatWeekdays.isEmpty { return "Once" }
        let sorted = Set(repeatWeekdays).sorted()
        if sorted == [1, 2, 3, 4, 5, 6, 7] { return "Every day" }
        if sorted == [2, 3, 4, 5, 6] { return "Weekdays" }
        if sorted == [1, 7] { return "Weekends" }
        let labels = ["", "Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        return sorted.compactMap { $0 >= 1 && $0 <= 7 ? labels[$0] : nil }.joined(separator: " ")
    }

    func nextFireDate(from now: Date = Date()) -> Date? {
        guard isEnabled else { return nil }
        let cal = Calendar.current
        if repeatWeekdays.isEmpty {
            var comps = cal.dateComponents([.year, .month, .day], from: now)
            comps.hour = hour
            comps.minute = minute
            comps.second = 0
            guard let candidate = cal.date(from: comps) else { return nil }
            return candidate > now ? candidate : cal.date(byAdding: .day, value: 1, to: candidate)
        }

        let targetDays = Set(repeatWeekdays)
        for dayOffset in 0..<8 {
            guard let baseDay = cal.date(byAdding: .day, value: dayOffset, to: now) else { continue }
            let weekday = cal.component(.weekday, from: baseDay)
            guard targetDays.contains(weekday) else { continue }
            var comps = cal.dateComponents([.year, .month, .day], from: baseDay)
            comps.hour = hour
            comps.minute = minute
            comps.second = 0
            if let candidate = cal.date(from: comps), candidate > now {
                return candidate
            }
        }
        return nil
    }
}

enum NotchDisplayMode: String, Codable, CaseIterable, Identifiable {
    case auto
    case floatingPill
    case physicalNotch

    var id: String { rawValue }

    var title: String {
        switch self {
        case .auto: return "Auto-Detect"
        case .floatingPill: return "Floating Pill (Neo / Air M1)"
        case .physicalNotch: return "Physical Notch Dock"
        }
    }
}

enum NotchVerticalPlacement: String, Codable, CaseIterable, Identifiable {
    case menuBarOverlay
    case belowMenuBar

    var id: String { rawValue }

    var title: String {
        switch self {
        case .menuBarOverlay: return "Inside Menu Bar"
        case .belowMenuBar: return "Below Menu Bar"
        }
    }
}

struct NotchSettings: Codable, Equatable {
    var displayMode: NotchDisplayMode = .auto
    var verticalPlacement: NotchVerticalPlacement = .belowMenuBar
    var hoverToExpand: Bool = true
    var autoCollapseDelay: Double = 0.35
    var collapsedPillWidth: Double = 216
    var preferredMusicSource: MusicSource = .auto
    var showClockInPill: Bool = true
    var showBatteryInPill: Bool = true
    var showStandByOnLockHint: Bool = true
    var showNotesOnLockScreen: Bool = true
    var showMusicOnLockScreen: Bool = true
    var followActiveScreen: Bool = true
    var launchAtLogin: Bool = false
    var subtleHaptics: Bool = true
}

struct DisplayProfile: Equatable {
    let screenName: String
    let hasPhysicalNotch: Bool
    let notchWidth: CGFloat
    let notchHeight: CGFloat
    let menuBarHeight: CGFloat
    let screenFrame: CGRect
    let visibleFrame: CGRect

    var deviceLabel: String {
        if hasPhysicalNotch {
            return "Notched Display"
        }
        let pxW = Int(screenFrame.width)
        let pxH = Int(screenFrame.height)
        if (pxW == 1204 && pxH == 753) || (pxW == 1470 && pxH == 920) {
            return "MacBook Neo (Notchless)"
        }
        if pxW == 1440 && pxH == 900 || pxW == 1280 && pxH == 800 || pxW == 1680 && pxH == 1050 {
            return "MacBook Air / Notchless"
        }
        return "Notchless Display"
    }
}

/// Written to ~/Library/Application Support/NeoNotch/shared_state.json so the
/// companion NeoNotchSaver.saver Lock Screen / Screen Saver stays in sync.
struct SharedLockScreenState: Codable, Equatable {
    var updatedAt: Date
    var deviceLabel: String
    var trackTitle: String
    var trackArtist: String
    var isPlaying: Bool
    var trackProgress: Double
    var nextAlarmTime: String?
    var nextAlarmLabel: String?
    var pinnedNoteTitle: String?
    var pinnedNoteBody: String?
    var activeTimerRemaining: Int?
    var activeTimerLabel: String?
    var batteryPercent: Int?
    var isCharging: Bool
    var showNotes: Bool
    var showMusic: Bool
}
