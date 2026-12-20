import AppKit
import Foundation
import SwiftUI

final class NotchPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

@MainActor
final class NotchWindowController: NSWindowController {
    private let appState: AppState
    private let hostingView: NSHostingView<NotchRootView>
    private var hoverMonitor: Timer?
    private var collapseWorkItem: DispatchWorkItem?
    private var screenObserver: NSObjectProtocol?

    private let panelCanvasWidth: CGFloat = 560
    private let panelCanvasHeight: CGFloat = 380

    init(appState: AppState) {
        self.appState = appState
        self.hostingView = NSHostingView(rootView: NotchRootView(state: appState))

        let panel = NotchPanel(
            contentRect: NSRect(x: 0, y: 0, width: 560, height: 380),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.hidesOnDeactivate = false
        panel.isMovable = false
        panel.acceptsMouseMovedEvents = true
        panel.contentView = hostingView

        super.init(window: panel)

        appState.onGeometryChange = { [weak self] in
            self?.repositionWindow()
        }

        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.appState.refreshDisplayProfile()
                self?.repositionWindow()
            }
        }

        repositionWindow()
        startHoverTracking()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        hoverMonitor?.invalidate()
        if let screenObserver {
            NotificationCenter.default.removeObserver(screenObserver)
        }
    }

    func repositionWindow() {
        guard let window else { return }
        appState.refreshDisplayProfile()
        let profile = appState.displayProfile
        let originX = profile.screenFrame.midX - (panelCanvasWidth / 2)
        let originY = DisplayDetector.pillOriginY(
            for: profile,
            panelHeight: panelCanvasHeight,
            mode: appState.settings.displayMode,
            placement: appState.settings.verticalPlacement
        )
        window.setFrame(
            NSRect(x: originX, y: originY, width: panelCanvasWidth, height: panelCanvasHeight),
            display: true
        )
    }

    private func startHoverTracking() {
        hoverMonitor?.invalidate()
        hoverMonitor = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.updateHoverState()
            }
        }
    }

    private func updateHoverState() {
        guard let window, !appState.isStandByVisible else { return }
        if appState.settings.followActiveScreen {
            let previousName = appState.displayProfile.screenName
            appState.refreshDisplayProfile()
            if appState.displayProfile.screenName != previousName {
                repositionWindow()
            }
        }

        let mouse = NSEvent.mouseLocation
        let hitRect = activeHitRect(in: window.frame)
        let isInside = hitRect.contains(mouse)

        if appState.isHovering != isInside {
            appState.isHovering = isInside
        }

        // Allow clicks to pass through transparent outer canvas so menu bar / windows beneath stay usable.
        window.ignoresMouseEvents = !isInside && !appState.isExpanded

        guard appState.settings.hoverToExpand else { return }
        // Don't auto-collapse while an alarm or finished timer alert is actively demanding attention.
        if appState.alarms.ringingAlarm != nil || appState.alarms.timerFinishedBanner {
            collapseWorkItem?.cancel()
            return
        }

        if isInside {
            collapseWorkItem?.cancel()
            if !appState.isExpanded {
                appState.setExpanded(true)
            }
        } else if appState.isExpanded {
            if collapseWorkItem == nil {
                let item = DispatchWorkItem { [weak self] in
                    guard let self else { return }
                    self.collapseWorkItem = nil
                    if !self.appState.isHovering {
                        self.appState.setExpanded(false)
                    }
                }
                collapseWorkItem = item
                DispatchQueue.main.asyncAfter(deadline: .now() + appState.settings.autoCollapseDelay, execute: item)
            }
        } else {
            collapseWorkItem?.cancel()
            collapseWorkItem = nil
        }
    }

    private func activeHitRect(in frame: NSRect) -> NSRect {
        let usesNotch = DisplayDetector.usesNotchDockStyle(
            for: appState.displayProfile,
            mode: appState.settings.displayMode
        )

        if appState.isExpanded {
            let width: CGFloat = 468
            let height: CGFloat = 332
            return NSRect(
                x: frame.midX - width / 2,
                y: frame.maxY - height,
                width: width,
                height: height
            )
        } else {
            let pillWidth = CGFloat(max(appState.settings.collapsedPillWidth, Double(appState.displayProfile.notchWidth)))
            let pillHeight: CGFloat = usesNotch ? max(appState.displayProfile.notchHeight, 34) : 36
            return NSRect(
                x: frame.midX - pillWidth / 2 - 12,
                y: frame.maxY - pillHeight - 6,
                width: pillWidth + 24,
                height: pillHeight + 10
            )
        }
    }
}
