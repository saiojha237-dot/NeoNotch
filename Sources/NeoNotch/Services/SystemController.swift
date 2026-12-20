import AppKit
import Combine
import Foundation
import IOKit.ps
import ServiceManagement

@MainActor
final class SystemController: ObservableObject {
    @Published var volume: Double = 50
    @Published var isMuted: Bool = false
    @Published var isDarkMode: Bool = true
    @Published var batteryPercent: Int?
    @Published var isCharging: Bool = false

    private var refreshTimer: Timer?
    private let scriptQueue = DispatchQueue(label: "com.neonotch.system.osascript", qos: .utility)

    init() {
        refreshNow()
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 10.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refreshBatteryAndAppearance()
            }
        }
    }

    deinit {
        refreshTimer?.invalidate()
    }

    func refreshNow() {
        refreshBatteryAndAppearance()
        fetchVolume()
    }

    func refreshBatteryAndAppearance() {
        let batt = Self.readBatteryState()
        batteryPercent = batt.percent
        isCharging = batt.isCharging
        let appearance = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua])
        isDarkMode = (appearance == .darkAqua)
    }

    func fetchVolume() {
        scriptQueue.async { [weak self] in
            let script = """
            set vol to output volume of (get volume settings)
            set muted to output muted of (get volume settings)
            return (vol as string) & "," & (muted as string)
            """
            guard let raw = Self.runOsaScript(script) else { return }
            let parts = raw.components(separatedBy: ",")
            guard parts.count == 2 else { return }
            let vol = Double(parts[0]) ?? 50
            let muted = parts[1] == "true"
            DispatchQueue.main.async {
                self?.volume = vol
                self?.isMuted = muted
            }
        }
    }

    func setVolume(_ value: Double) {
        let clamped = Int(min(max(value, 0), 100))
        volume = Double(clamped)
        isMuted = clamped == 0
        scriptQueue.async {
            _ = Self.runOsaScript("set volume output volume \(clamped)")
        }
    }

    func toggleMute() {
        let next = !isMuted
        isMuted = next
        scriptQueue.async {
            _ = Self.runOsaScript("set volume output muted \(next ? "true" : "false")")
        }
    }

    func toggleDarkMode() {
        isDarkMode.toggle()
        scriptQueue.async {
            _ = Self.runOsaScript("""
            tell application "System Events"
                tell appearance preferences
                    set dark mode to not dark mode
                end tell
            end tell
            """)
        }
    }

    func lockMacScreen() {
        scriptQueue.async {
            _ = Self.runOsaScript("""
            tell application "System Events" to keystroke "q" using {control down, command down}
            """)
        }
    }

    func startScreenSaver() {
        if let url = URL(string: "file:///System/Library/CoreServices/ScreenSaverEngine.app") {
            NSWorkspace.shared.openApplication(at: url, configuration: .init())
        }
    }

    func openSystemSettingsPane(_ pane: String) {
        if let url = URL(string: "x-apple.systempreferences:com.apple.\(pane)") {
            NSWorkspace.shared.open(url)
        }
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            // Silently ignore when running from unsigned dev folder.
        }
    }

    nonisolated private static func readBatteryState() -> (percent: Int?, isCharging: Bool) {
        guard let blob = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(blob)?.takeRetainedValue() as? [CFTypeRef],
              let first = list.first,
              let desc = IOPSGetPowerSourceDescription(blob, first)?.takeUnretainedValue() as? [String: Any] else {
            return (nil, false)
        }

        let current = desc[kIOPSCurrentCapacityKey as String] as? Int
        let maxCap = desc[kIOPSMaxCapacityKey as String] as? Int ?? 100
        let charging = (desc[kIOPSIsChargingKey as String] as? Bool) ?? false

        if let current, maxCap > 0 {
            let pct = Int((Double(current) / Double(maxCap)) * 100.0)
            return (min(max(pct, 0), 100), charging)
        }
        return (nil, charging)
    }

    nonisolated private static func runOsaScript(_ source: String) -> String? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = ["-e", source]
        let outPipe = Pipe()
        process.standardOutput = outPipe
        process.standardError = Pipe()
        do {
            try process.run()
            process.waitUntilExit()
        } catch {
            return nil
        }
        guard process.terminationStatus == 0 else { return nil }
        let data = outPipe.fileHandleForReading.readDataToEndOfFile()
        return String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
