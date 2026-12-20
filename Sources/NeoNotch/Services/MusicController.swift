import AppKit
import Combine
import Foundation

@MainActor
final class MusicController: ObservableObject {
    @Published var currentTrack: TrackInfo = .empty
    @Published var artworkImage: NSImage?
    @Published var preferredSource: MusicSource = .auto
    @Published var isAutomationAvailable: Bool = true
    @Published var statusNote: String?

    private var pollTimer: Timer?
    private var lastArtworkURL: String?
    private let scriptQueue = DispatchQueue(label: "com.neonotch.music.osascript", qos: .utility)

    init() {
        startPolling()
    }

    deinit {
        pollTimer?.invalidate()
    }

    func startPolling() {
        pollTimer?.invalidate()
        pollNow()
        pollTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.pollNow()
            }
        }
    }

    func pollNow() {
        let source = preferredSource
        scriptQueue.async { [weak self] in
            let track = Self.fetchActiveTrack(preferred: source)
            DispatchQueue.main.async {
                guard let self else { return }
                if let track {
                    self.currentTrack = track
                    self.statusNote = nil
                    self.loadArtworkIfNeeded(from: track.artworkURL)
                } else {
                    self.currentTrack = .empty
                    self.artworkImage = nil
                    self.lastArtworkURL = nil
                }
            }
        }
    }

    func togglePlayPause() {
        let source = activeCommandTarget()
        let script = commandScript(app: source, action: "playpause")
        runCommand(script) { [weak self] in
            self?.pollNow()
        }
    }

    func nextTrack() {
        let source = activeCommandTarget()
        let script = commandScript(app: source, action: "next track")
        runCommand(script) { [weak self] in
            self?.pollNow()
        }
    }

    func previousTrack() {
        let source = activeCommandTarget()
        let script = commandScript(app: source, action: "previous track")
        runCommand(script) { [weak self] in
            self?.pollNow()
        }
    }

    func seek(to fraction: Double) {
        let clamped = min(max(fraction, 0), 1)
        guard currentTrack.duration > 0 else { return }
        let targetSeconds = currentTrack.duration * clamped
        currentTrack.position = targetSeconds
        let source = activeCommandTarget()
        let script = """
        if application "\(source)" is running then
            tell application "\(source)" to set player position to \(targetSeconds)
        end if
        """
        runCommand(script) { [weak self] in
            self?.pollNow()
        }
    }

    func openActivePlayer() {
        let target = activeCommandTarget()
        if let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: target == "Spotify" ? "com.spotify.client" : "com.apple.Music") {
            NSWorkspace.shared.openApplication(at: appURL, configuration: .init())
        }
    }

    private func activeCommandTarget() -> String {
        switch preferredSource {
        case .appleMusic:
            return "Music"
        case .spotify:
            return "Spotify"
        case .auto:
            if currentTrack.sourceName == "Spotify" { return "Spotify" }
            if currentTrack.sourceName == "Music" { return "Music" }
            if Self.isAppRunning(bundleId: "com.spotify.client") { return "Spotify" }
            return "Music"
        }
    }

    private func commandScript(app: String, action: String) -> String {
        """
        if application "\(app)" is running then
            tell application "\(app)" to \(action)
        else
            tell application "\(app)" to activate
        end if
        """
    }

    private func runCommand(_ script: String, completion: @escaping () -> Void) {
        scriptQueue.async { [weak self] in
            let output = Self.runOsaScript(script)
            DispatchQueue.main.async {
                if output.error != nil {
                    self?.isAutomationAvailable = false
                    self?.statusNote = "Allow Automation for Music/Spotify in System Settings"
                } else {
                    self?.isAutomationAvailable = true
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    completion()
                }
            }
        }
    }

    private func loadArtworkIfNeeded(from urlString: String?) {
        guard let urlString, !urlString.isEmpty else {
            artworkImage = nil
            lastArtworkURL = nil
            return
        }
        guard urlString != lastArtworkURL, let url = URL(string: urlString) else { return }
        lastArtworkURL = urlString

        URLSession.shared.dataTask(with: url) { [weak self] data, _, _ in
            guard let data, let image = NSImage(data: data) else { return }
            DispatchQueue.main.async {
                self?.artworkImage = image
            }
        }.resume()
    }

    nonisolated private static func isAppRunning(bundleId: String) -> Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: bundleId).isEmpty
    }

    nonisolated private static func fetchActiveTrack(preferred: MusicSource) -> TrackInfo? {
        let tryOrder: [String]
        switch preferred {
        case .appleMusic: tryOrder = ["Music"]
        case .spotify: tryOrder = ["Spotify"]
        case .auto: tryOrder = ["Spotify", "Music"]
        }

        for appName in tryOrder {
            let bundleId = appName == "Spotify" ? "com.spotify.client" : "com.apple.Music"
            guard isAppRunning(bundleId: bundleId) else { continue }
            if let track = appName == "Spotify" ? querySpotify() : queryAppleMusic() {
                if track.isPlaying || preferred != .auto {
                    return track
                }
                // Keep paused track if nothing else is playing.
                if let fallback = tryOrder.last, fallback == appName {
                    return track
                }
            }
        }
        return nil
    }

    nonisolated private static func querySpotify() -> TrackInfo? {
        let script = """
        tell application "Spotify"
            set pState to player state as string
            if pState is "stopped" then return ""
            set tName to name of current track
            set tArtist to artist of current track
            set tAlbum to album of current track
            set tDur to (duration of current track) / 1000.0
            set tPos to player position
            set tArt to artwork url of current track
            return pState & "||" & tName & "||" & tArtist & "||" & tAlbum & "||" & tDur & "||" & tPos & "||" & tArt
        end tell
        """
        let res = runOsaScript(script)
        guard let raw = res.output, !raw.isEmpty else { return nil }
        let parts = raw.components(separatedBy: "||")
        guard parts.count >= 6 else { return nil }
        return TrackInfo(
            title: parts[1],
            artist: parts[2],
            album: parts[3],
            duration: Double(parts[4]) ?? 0,
            position: Double(parts[5]) ?? 0,
            isPlaying: parts[0] == "playing",
            sourceName: "Spotify",
            artworkURL: parts.count >= 7 ? parts[6] : nil
        )
    }

    nonisolated private static func queryAppleMusic() -> TrackInfo? {
        let script = """
        tell application "Music"
            set pState to player state as string
            if pState is "stopped" then return ""
            set tName to name of current track
            set tArtist to artist of current track
            set tAlbum to album of current track
            set tDur to duration of current track
            set tPos to player position
            return pState & "||" & tName & "||" & tArtist & "||" & tAlbum & "||" & tDur & "||" & tPos
        end tell
        """
        let res = runOsaScript(script)
        guard let raw = res.output, !raw.isEmpty else { return nil }
        let parts = raw.components(separatedBy: "||")
        guard parts.count >= 6 else { return nil }
        return TrackInfo(
            title: parts[1],
            artist: parts[2],
            album: parts[3],
            duration: Double(parts[4]) ?? 0,
            position: Double(parts[5]) ?? 0,
            isPlaying: parts[0] == "playing",
            sourceName: "Music",
            artworkURL: nil
        )
    }

    nonisolated private static func runOsaScript(_ source: String) -> (output: String?, error: String?) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = ["-e", source]

        let outPipe = Pipe()
        let errPipe = Pipe()
        process.standardOutput = outPipe
        process.standardError = errPipe

        do {
            try process.run()
            process.waitUntilExit()
        } catch {
            return (nil, error.localizedDescription)
        }

        let outData = outPipe.fileHandleForReading.readDataToEndOfFile()
        let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
        let outText = String(data: outData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
        let errText = String(data: errData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)

        if process.terminationStatus != 0 {
            return (nil, errText?.isEmpty == false ? errText : "osascript failed")
        }
        return (outText, nil)
    }
}
