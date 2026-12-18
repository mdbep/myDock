import AppKit
import SwiftUI

/// Lo que suena en Spotify o Música.
///
/// macOS ya no deja a apps de terceros leer el "Ahora suena" global, así que se escuchan
/// los avisos que publican Spotify y Música (no requiere permisos) y los controles se envían
/// por AppleScript (macOS pide permiso la primera vez).
@MainActor
final class NowPlaying: ObservableObject {
    static let shared = NowPlaying()

    enum Source: String {
        case spotify = "com.spotify.client"
        case music = "com.apple.Music"

        var name: String { self == .spotify ? "Spotify" : "Música" }
        var notification: Notification.Name {
            Notification.Name(self == .spotify ? "com.spotify.client.PlaybackStateChanged" : "com.apple.Music.playerInfo")
        }
    }

    struct Track: Equatable {
        var title: String
        var artist: String
        var album: String
        var source: Source
        var id: String
    }

    @Published private(set) var track: Track?
    @Published private(set) var isPlaying = false
    @Published private(set) var artwork: NSImage?
    @Published private(set) var accent: Color?

    private var started = false
    private var artworkKey = ""
    /// En pruebas, los controles no envían nada a ninguna app.
    var debugMode = false

    func start() {
        guard !started else { return }
        started = true
        for source in [Source.spotify, .music] {
            DistributedNotificationCenter.default().addObserver(
                forName: source.notification, object: nil, queue: .main
            ) { [weak self] note in
                let info = note.userInfo ?? [:]
                let state = info["Player State"] as? String ?? ""
                let title = info["Name"] as? String ?? ""
                let artist = info["Artist"] as? String ?? ""
                let album = info["Album"] as? String ?? ""
                let id = info["Track ID"] as? String ?? ""
                MainActor.assumeIsolated {
                    self?.update(source: source, state: state, title: title, artist: artist, album: album, id: id)
                }
            }
        }
        // Estado inicial: solo si el usuario ya concedió el permiso (nunca se pregunta al arrancar).
        for source in [Source.spotify, .music] where isRunning(source) && automationGranted(source) {
            query(source)
        }
    }

    private func update(source: Source, state: String, title: String, artist: String, album: String, id: String) {
        let playing = state.lowercased() == "playing"
        if title.isEmpty || state.lowercased() == "stopped" {
            if track?.source == source {
                withAnimation(.dockSnappy) {
                    isPlaying = false
                    if state.lowercased() == "stopped" { track = nil; artwork = nil; accent = nil; artworkKey = "" }
                }
            }
            return
        }
        // Si otra fuente está sonando, un "pausa" de esta no la pisa.
        if !playing, let current = track, current.source != source, isPlaying { return }

        let new = Track(title: title, artist: artist, album: album, source: source, id: id)
        withAnimation(.dockSnappy) {
            track = new
            isPlaying = playing
        }
        loadArtwork(for: new)
    }

    // MARK: Controles

    private var target: Source? {
        if let track { return track.source }
        if isRunning(.spotify) { return .spotify }
        if isRunning(.music) { return .music }
        return nil
    }

    func playPause() {
        if debugMode {
            Debug.log("playPause-button")
            isPlaying.toggle()
            return
        }
        guard let target else {
            // Nada abierto: se abre Música.
            NSWorkspace.shared.openApplication(
                at: URL(fileURLWithPath: "/System/Applications/Music.app"), configuration: .init()
            )
            return
        }
        withAnimation(.dockSnappy) { isPlaying.toggle() }
        send("playpause", to: target)
    }

    func next() { if !debugMode, let target { send("next track", to: target) } }
    func previous() { if !debugMode, let target { send("previous track", to: target) } }

    func openSource() {
        guard let target, let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: target.rawValue) else { return }
        NSWorkspace.shared.openApplication(at: url, configuration: .init())
    }

    private func send(_ command: String, to source: Source) {
        DockActions.runAppleScript("tell application id \"\(source.rawValue)\" to \(command)") { [weak self] _ in
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(350))
                self?.query(source)
            }
        }
    }

    private func query(_ source: Source) {
        let sep = "|||"
        let idPart = source == .spotify ? "(id of current track)" : "\"\""
        let script = """
        tell application id "\(source.rawValue)"
            if player state is stopped then return "stopped"
            return (player state as text) & "\(sep)" & (name of current track) & "\(sep)" & (artist of current track) & "\(sep)" & (album of current track) & "\(sep)" & \(idPart)
        end tell
        """
        DockActions.runAppleScript(script) { [weak self] output in
            let parts = output.components(separatedBy: sep)
            guard parts.count >= 4 else { return }
            self?.update(
                source: source, state: parts[0], title: parts[1], artist: parts[2],
                album: parts[3], id: parts.count > 4 ? parts[4] : ""
            )
        }
    }

    private func isRunning(_ source: Source) -> Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: source.rawValue).isEmpty
    }

    private func automationGranted(_ source: Source) -> Bool {
        let target = NSAppleEventDescriptor(bundleIdentifier: source.rawValue)
        return AEDeterminePermissionToAutomateTarget(target.aeDesc, typeWildCard, typeWildCard, false) == noErr
    }

    // MARK: Carátula

    private func loadArtwork(for track: Track) {
        let key = "\(track.source.rawValue)|\(track.title)|\(track.artist)"
        guard key != artworkKey else { return }
        artworkKey = key
        Task {
            let image = await fetchArtwork(for: track)
            guard artworkKey == key else { return }
            withAnimation(.easeInOut(duration: 0.35)) {
                artwork = image
                accent = image.flatMap(Self.averageColor)
            }
        }
    }

    private func fetchArtwork(for track: Track) async -> NSImage? {
        var imageURL: URL?
        if track.source == .spotify, let id = track.id.split(separator: ":").last {
            let endpoint = "https://open.spotify.com/oembed?url=https://open.spotify.com/track/\(id)"
            if let url = URL(string: endpoint),
               let (data, _) = try? await URLSession.shared.data(from: url),
               let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let thumb = root["thumbnail_url"] as? String {
                imageURL = URL(string: thumb)
            }
        }
        if imageURL == nil {
            var components = URLComponents(string: "https://itunes.apple.com/search")!
            components.queryItems = [
                .init(name: "term", value: "\(track.artist) \(track.title)"),
                .init(name: "entity", value: "song"),
                .init(name: "limit", value: "1"),
            ]
            if let url = components.url,
               let (data, _) = try? await URLSession.shared.data(from: url),
               let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let first = (root["results"] as? [[String: Any]])?.first,
               let art = first["artworkUrl100"] as? String {
                imageURL = URL(string: art.replacingOccurrences(of: "100x100", with: "400x400"))
            }
        }
        guard let imageURL, let (data, _) = try? await URLSession.shared.data(from: imageURL) else { return nil }
        return NSImage(data: data)
    }

    private static func averageColor(_ image: NSImage) -> Color? {
        guard let cg = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
        var pixel = [UInt8](repeating: 0, count: 4)
        guard let context = CGContext(
            data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        context.interpolationQuality = .medium
        context.draw(cg, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return Color(red: Double(pixel[0]) / 255, green: Double(pixel[1]) / 255, blue: Double(pixel[2]) / 255)
    }

    // MARK: Depuración

    func debugSetFake() {
        started = true
        track = Track(title: "Midnight City", artist: "M83", album: "Hurry Up, We're Dreaming", source: .spotify, id: "")
        isPlaying = true
        loadArtwork(for: track!)
    }
}
