import AppKit
import Foundation
import SwiftUI

@MainActor
final class StandByWindowController: NSWindowController {
    private let appState: AppState
    private var keyMonitor: Any?

    init(appState: AppState) {
        self.appState = appState
        let screenFrame = DisplayDetector.activeScreen(followCursor: true)?.frame
            ?? NSRect(x: 0, y: 0, width: 1470, height: 920)

        let window = NSWindow(
            contentRect: screenFrame,
            styleMask: [.borderless, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.level = .screenSaver
        window.backgroundColor = .black
        window.isOpaque = true
        window.hasShadow = false
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        window.contentView = NSHostingView(rootView: StandByOverlayView(state: appState))

        super.init(window: window)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func show() {
        guard let window else { return }
        if let screen = DisplayDetector.activeScreen(followCursor: true) {
            window.setFrame(screen.frame, display: true)
        }
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        if keyMonitor == nil {
            keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                if event.keyCode == 53 { // Escape
                    self?.appState.setStandBy(false)
                    return nil
                }
                return event
            }
        }
    }

    func hide() {
        window?.orderOut(nil)
        if let keyMonitor {
            NSEvent.removeMonitor(keyMonitor)
            self.keyMonitor = nil
        }
    }
}
