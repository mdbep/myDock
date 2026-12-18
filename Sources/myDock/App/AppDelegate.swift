import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    static let shared = AppDelegate()

    private let store = DockStore.shared
    private var statusItem: NSStatusItem?
    private var settingsWindow: NSWindow?
    private var onboardingWindow: NSWindow?
    private var signalSources: [DispatchSourceSignal] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        DockController.shared.start()
        WindowCatalog.forgetGrantedRequests()
        NowPlaying.shared.start()
        setupStatusItem()
        installSignalHandlers()

        let debugging = Debug.handleArguments()
        if !debugging {
            if store.settings.hideSystemDock && !SystemDock.isHiddenByUs {
                SystemDock.hide()
            }
            if store.isFirstLaunch || CommandLine.arguments.contains("--welcome") { showOnboarding() }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        store.saveNow()
        QuickLook.shared.close()
        Caffeine.shared.stop()
        if SystemDock.isHiddenByUs { SystemDock.restore() }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSettings(tab: .appearance)
        return false
    }

    /// Si el sistema pide cerrar la app (cierre de sesión, `kill`), se sale ordenadamente
    /// para que el Dock de macOS vuelva a aparecer.
    private func installSignalHandlers() {
        for code in [SIGTERM, SIGINT] {
            signal(code, SIG_IGN)
            let source = DispatchSource.makeSignalSource(signal: code, queue: .main)
            source.setEventHandler { NSApp.terminate(nil) }
            source.resume()
            signalSources.append(source)
        }
    }

    // MARK: Barra de menús

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "dock.rectangle", accessibilityDescription: "myDock")

        let menu = NSMenu()
        menu.addItem(withTitle: "Ajustes de myDock…", action: #selector(openSettings), keyEquivalent: ",").target = self
        menu.addItem(withTitle: "Galería de widgets…", action: #selector(openGallery), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Acerca de myDock", action: #selector(openAbout), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Salir de myDock", action: #selector(quit), keyEquivalent: "q").target = self
        item.menu = menu
        statusItem = item
    }

    @objc private func openSettings() { showSettings(tab: .appearance) }
    @objc private func openGallery() { showSettings(tab: .widgets) }
    @objc private func openAbout() { showSettings(tab: .about) }
    @objc private func quit() { NSApp.terminate(nil) }

    // MARK: Ventanas

    func showSettings(tab: SettingsTab) {
        SettingsNavigation.shared.tab = tab
        if settingsWindow == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 800, height: 600),
                styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                backing: .buffered, defer: false
            )
            window.title = "myDock"
            window.titlebarAppearsTransparent = true
            window.toolbarStyle = .unified
            window.isReleasedWhenClosed = false
            window.contentViewController = NSHostingController(rootView: SettingsView())
            window.setContentSize(NSSize(width: 800, height: 600))
            window.center()
            window.delegate = self
            settingsWindow = window
        }
        if let window = settingsWindow, window.contentViewController == nil {
            let frame = window.frame
            window.contentViewController = NSHostingController(rootView: SettingsView())
            window.setFrame(frame, display: false)
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        if let window = notification.object as? NSWindow, window === settingsWindow {
            window.contentViewController = nil
        }
    }

    func showOnboarding() {
        let controller = NSHostingController(rootView: OnboardingView { [weak self] hideSystemDock in
            self?.onboardingWindow?.close()
            self?.onboardingWindow = nil
            if hideSystemDock { self?.setSystemDockHidden(true) }
        })
        let window = NSWindow(contentViewController: controller)
        window.styleMask = [.titled, .closable, .fullSizeContentView]
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.center()
        onboardingWindow = window
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    /// Oculta o restaura el Dock de macOS y recoloca myDock cuando el sistema termina.
    func setSystemDockHidden(_ hidden: Bool) {
        store.settings.hideSystemDock = hidden
        if hidden { SystemDock.hide() } else { SystemDock.restore() }
        for delay in [0.8, 1.8, 3.0] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                DockController.shared.reposition()
            }
        }
    }
}
