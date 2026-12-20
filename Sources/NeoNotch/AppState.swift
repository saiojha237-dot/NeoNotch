import AppKit
import Combine
import Foundation
import SwiftUI

@MainActor
final class AppState: ObservableObject {
    @Published var isExpanded: Bool = false
    @Published var selectedTab: NotchTab = .music
    @Published var isStandByVisible: Bool = false
    @Published var isHovering: Bool = false
    @Published var currentTime: Date = Date()

    @Published var notes: [QuickNote] = []
    @Published var settings: NotchSettings {
        didSet {
            PersistenceManager.shared.saveSettings(settings)
            music.preferredSource = settings.preferredMusicSource
            system.setLaunchAtLogin(settings.launchAtLogin)
            onGeometryChange?()
            exportSharedLockScreenState()
        }
    }
    @Published var displayProfile: DisplayProfile

    let music = MusicController()
    let alarms = AlarmTimerManager()
    let system = SystemController()

    var onGeometryChange: (() -> Void)?
    var onStandByToggle: ((Bool) -> Void)?

    private var clockTimer: Timer?
    private var cancellables = Set<AnyCancellable>()

    init() {
        let loadedSettings = PersistenceManager.shared.loadSettings()
        self.settings = loadedSettings
        self.notes = PersistenceManager.shared.loadNotes()

        let initialScreen = DisplayDetector.activeScreen(followCursor: loadedSettings.followActiveScreen)
            ?? NSScreen.screens.first
        if let screen = initialScreen {
            self.displayProfile = DisplayDetector.profile(for: screen)
        } else {
            self.displayProfile = DisplayProfile(
                screenName: "Display",
                hasPhysicalNotch: false,
                notchWidth: 0,
                notchHeight: 24,
                menuBarHeight: 24,
                screenFrame: CGRect(x: 0, y: 0, width: 1470, height: 920),
                visibleFrame: CGRect(x: 0, y: 0, width: 1470, height: 896)
            )
        }

        music.preferredSource = loadedSettings.preferredMusicSource

        alarms.onStateChange = { [weak self] in
            guard let self else { return }
            if self.alarms.ringingAlarm != nil || self.alarms.timerFinishedBanner {
                self.selectedTab = .alarms
                self.setExpanded(true)
            }
            self.exportSharedLockScreenState()
        }

        music.$currentTrack
            .sink { [weak self] _ in
                self?.exportSharedLockScreenState()
            }
            .store(in: &cancellables)

        system.$batteryPercent
            .sink { [weak self] _ in
                self?.exportSharedLockScreenState()
            }
            .store(in: &cancellables)

        startClock()
        exportSharedLockScreenState()
    }

    deinit {
        clockTimer?.invalidate()
    }

    private func startClock() {
        clockTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.currentTime = Date()
                if self.alarms.isTimerRunning || Int(self.currentTime.timeIntervalSince1970) % 5 == 0 {
                    self.exportSharedLockScreenState()
                }
            }
        }
    }

    func refreshDisplayProfile() {
        guard let screen = DisplayDetector.activeScreen(followCursor: settings.followActiveScreen) else { return }
        let updated = DisplayDetector.profile(for: screen)
        if updated != displayProfile {
            displayProfile = updated
            exportSharedLockScreenState()
        }
    }

    func setExpanded(_ expanded: Bool) {
        guard isExpanded != expanded else { return }
        withAnimation(.spring(response: 0.34, dampingFraction: 0.80)) {
            isExpanded = expanded
        }
        onGeometryChange?()
    }

    func toggleExpanded() {
        setExpanded(!isExpanded)
    }

    func setStandBy(_ visible: Bool) {
        isStandByVisible = visible
        onStandByToggle?(visible)
    }

    // MARK: - Notes CRUD

    var pinnedNote: QuickNote? {
        notes.first(where: { $0.isPinned }) ?? notes.first
    }

    func addNote(title: String, body: String, pin: Bool = false) {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedBody = body.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty || !trimmedBody.isEmpty else { return }
        var newNote = QuickNote(
            title: trimmedTitle.isEmpty ? "Quick Note" : trimmedTitle,
            body: trimmedBody,
            isPinned: pin
        )
        if pin {
            for idx in notes.indices { notes[idx].isPinned = false }
            newNote.isPinned = true
        }
        notes.insert(newNote, at: 0)
        saveNotes()
    }

    func updateNote(id: UUID, title: String, body: String) {
        guard let idx = notes.firstIndex(where: { $0.id == id }) else { return }
        notes[idx].title = title
        notes[idx].body = body
        notes[idx].updatedAt = Date()
        saveNotes()
    }

    func togglePinNote(id: UUID) {
        guard let idx = notes.firstIndex(where: { $0.id == id }) else { return }
        let next = !notes[idx].isPinned
        for i in notes.indices { notes[i].isPinned = false }
        notes[idx].isPinned = next
        saveNotes()
    }

    func deleteNote(id: UUID) {
        notes.removeAll { $0.id == id }
        saveNotes()
    }

    private func saveNotes() {
        PersistenceManager.shared.saveNotes(notes)
        exportSharedLockScreenState()
    }

    // MARK: - Shared Lock Screen / Saver Sync

    func exportSharedLockScreenState() {
        let nextAlarm = alarms.nextUpcomingAlarm()
        let note = pinnedNote
        let state = SharedLockScreenState(
            updatedAt: Date(),
            deviceLabel: displayProfile.deviceLabel,
            trackTitle: music.currentTrack.title,
            trackArtist: music.currentTrack.artist,
            isPlaying: music.currentTrack.isPlaying,
            trackProgress: music.currentTrack.progress,
            nextAlarmTime: nextAlarm?.alarm.formattedTime,
            nextAlarmLabel: nextAlarm?.alarm.label,
            pinnedNoteTitle: note?.title,
            pinnedNoteBody: note?.body,
            activeTimerRemaining: alarms.timerRemainingSeconds > 0 ? alarms.timerRemainingSeconds : nil,
            activeTimerLabel: alarms.timerRemainingSeconds > 0 ? alarms.timerLabel : nil,
            batteryPercent: system.batteryPercent,
            isCharging: system.isCharging,
            showNotes: settings.showNotesOnLockScreen,
            showMusic: settings.showMusicOnLockScreen
        )
        PersistenceManager.shared.writeSharedState(state)
    }
}
