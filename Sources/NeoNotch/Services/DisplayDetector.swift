import AppKit
import Foundation

enum DisplayDetector {
    static func activeScreen(followCursor: Bool) -> NSScreen? {
        if followCursor {
            let mouseLocation = NSEvent.mouseLocation
            if let screenUnderCursor = NSScreen.screens.first(where: { NSMouseInRect(mouseLocation, $0.frame, false) }) {
                return screenUnderCursor
            }
        }
        return NSScreen.main ?? NSScreen.screens.first
    }

    static func profile(for screen: NSScreen) -> DisplayProfile {
        let frame = screen.frame
        let visibleFrame = screen.visibleFrame
        let menuBarHeight = max(24, frame.maxY - visibleFrame.maxY)

        let topSafeInset = screen.safeAreaInsets.top
        let leftAux = screen.auxiliaryTopLeftArea
        let rightAux = screen.auxiliaryTopRightArea

        var hasNotch = false
        var notchWidth: CGFloat = 0
        var notchHeight: CGFloat = menuBarHeight

        if topSafeInset > 0, let left = leftAux, let right = rightAux {
            let computedGap = right.minX - left.maxX
            if computedGap > 40 {
                hasNotch = true
                notchWidth = computedGap
                notchHeight = topSafeInset
            }
        }

        return DisplayProfile(
            screenName: screen.localizedName,
            hasPhysicalNotch: hasNotch,
            notchWidth: notchWidth,
            notchHeight: notchHeight,
            menuBarHeight: menuBarHeight,
            screenFrame: frame,
            visibleFrame: visibleFrame
        )
    }

    static func pillOriginY(
        for profile: DisplayProfile,
        panelHeight: CGFloat,
        mode: NotchDisplayMode,
        placement: NotchVerticalPlacement
    ) -> CGFloat {
        let usePhysicalNotch: Bool
        switch mode {
        case .auto:
            usePhysicalNotch = profile.hasPhysicalNotch
        case .floatingPill:
            usePhysicalNotch = false
        case .physicalNotch:
            usePhysicalNotch = true
        }

        if usePhysicalNotch {
            // Hug the very top edge of the display so the pill blends seamlessly around the camera area.
            return profile.screenFrame.maxY - panelHeight
        }

        switch placement {
        case .menuBarOverlay:
            // Center floating pill cleanly over the top menu bar area (Dynamic Island look on Neo / Air M1).
            return profile.screenFrame.maxY - panelHeight - 4
        case .belowMenuBar:
            // Sit just beneath the menu bar so macOS menus are never obscured on notchless displays.
            return profile.visibleFrame.maxY - panelHeight - 8
        }
    }

    static func usesNotchDockStyle(for profile: DisplayProfile, mode: NotchDisplayMode) -> Bool {
        switch mode {
        case .auto: return profile.hasPhysicalNotch
        case .floatingPill: return false
        case .physicalNotch: return true
        }
    }
}
