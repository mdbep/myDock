import AppKit

MainActor.assumeIsolated {
    let app = NSApplication.shared
    app.delegate = AppDelegate.shared
    app.setActivationPolicy(.accessory)
    app.run()
}
