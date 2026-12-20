import AppKit
import SwiftUI

@main
struct NeoNotchApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var appState: AppState!
    private var notchWindowController: NotchWindowController!
    private var standByWindowController: StandByWindowController!
    private var statusItem: NSStatusItem!
    private var lockObserver: NSObjectProtocol?
    private var unlockObserver: NSObjectProtocol?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        appState = AppState()
        notchWindowController = NotchWindowController(appState: appState)
        standByWindowController = StandByWindowController(appState: appState)

        appState.onStandByToggle = { [weak self] visible in
            if visible {
                self?.standByWindowController.show()
            } else {
                self?.standByWindowController.hide()
            }
        }

        setupStatusItem()
        setupHotKeys()
        setupLockScreenObservers()

        notchWindowController.showWindow(nil)
    }

    func applicationWillTerminate(_ notification: Notification) {
        HotKeyManager.shared.unregisterAll()
        let distCenter = DistributedNotificationCenter.default()
        if let lockObserver { distCenter.removeObserver(lockObserver) }
        if let unlockObserver { distCenter.removeObserver(unlockObserver) }
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "capsule.tophalf.filled", accessibilityDescription: "NeoNotch")
            button.image?.isTemplate = true
        }

        let menu = NSMenu()
        menu.addItem(withTitle: "Toggle Notch (⌃⌥N)", action: #selector(toggleNotch), keyEquivalent: "")
        menu.addItem(withTitle: "StandBy Lock Mode (⌃⌥L)", action: #selector(toggleStandBy), keyEquivalent: "")
        menu.addItem(.separator())

        let musicItem = NSMenuItem(title: "Music Tab", action: #selector(openMusic), keyEquivalent: "")
        let notesItem = NSMenuItem(title: "Notes Tab", action: #selector(openNotes), keyEquivalent: "")
        let alarmsItem = NSMenuItem(title: "Alarms & Timer", action: #selector(openAlarms), keyEquivalent: "")
        let settingsItem = NSMenuItem(title: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        menu.addItem(musicItem)
        menu.addItem(notesItem)
        menu.addItem(alarmsItem)
        menu.addItem(settingsItem)
        menu.addItem(.separator())
        menu.addItem(withTitle: "Lock Mac (⌃⌘Q)", action: #selector(lockMac), keyEquivalent: "")
        menu.addItem(withTitle: "Quit NeoNotch", action: #selector(quitApp), keyEquivalent: "q")

        for item in menu.items {
            item.target = self
        }
        statusItem.menu = menu
    }

    private func setupHotKeys() {
        HotKeyManager.shared.onToggleNotch = { [weak self] in
            self?.appState.toggleExpanded()
        }
        HotKeyManager.shared.onToggleStandBy = { [weak self] in
            guard let self else { return }
            self.appState.setStandBy(!self.appState.isStandByVisible)
        }
        HotKeyManager.shared.registerDefaultHotKeys()
    }

    private func setupLockScreenObservers() {
        let distCenter = DistributedNotificationCenter.default()
        lockObserver = distCenter.addObserver(
            forName: Notification.Name("com.apple.screenIsLocked"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                // Refresh shared JSON right before Lock Screen / Screen Saver takes over.
                self?.appState.exportSharedLockScreenState()
            }
        }
        unlockObserver = distCenter.addObserver(
            forName: Notification.Name("com.apple.screenIsUnlocked"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.appState.refreshDisplayProfile()
                self?.notchWindowController.repositionWindow()
                self?.appState.music.pollNow()
            }
        }
    }

    @objc private func toggleNotch() {
        appState.toggleExpanded()
    }

    @objc private func toggleStandBy() {
        appState.setStandBy(!appState.isStandByVisible)
    }

    @objc private func openMusic() {
        appState.selectedTab = .music
        appState.setExpanded(true)
    }

    @objc private func openNotes() {
        appState.selectedTab = .notes
        appState.setExpanded(true)
    }

    @objc private func openAlarms() {
        appState.selectedTab = .alarms
        appState.setExpanded(true)
    }

    @objc private func openSettings() {
        appState.selectedTab = .settings
        appState.setExpanded(true)
    }

    @objc private func lockMac() {
        appState.exportSharedLockScreenState()
        appState.system.lockMacScreen()
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }
}
