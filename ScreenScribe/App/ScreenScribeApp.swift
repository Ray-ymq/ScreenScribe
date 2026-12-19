import AppKit
import SwiftUI

@main
struct ScreenScribeApp: App {
    @NSApplicationDelegateAdaptor(ScreenScribeAppDelegate.self) private var appDelegate
    @State private var model = AppModel()

    var body: some Scene {
        MenuBarExtra("幕语", systemImage: menuBarSymbol) {
            MenuBarContentView()
                .environment(model)
        }

        WindowGroup("幕语文稿", id: "transcript") {
            MainWindowView()
                .environment(model)
                .frame(minWidth: 780, minHeight: 520)
        }
        .defaultSize(width: 920, height: 680)
        .defaultLaunchBehavior(.presented)

        Settings {
            SettingsView()
                .environment(model)
                .frame(width: 520, height: 380)
        }
    }

    private var menuBarSymbol: String {
        switch model.state {
        case .recording: "record.circle.fill"
        case .paused: "pause.circle.fill"
        case .finalizing: "waveform.badge.magnifyingglass"
        case .failed: "exclamationmark.triangle.fill"
        default: "waveform"
        }
    }
}

@MainActor
private final class ScreenScribeAppDelegate: NSObject, NSApplicationDelegate {
    func applicationWillFinishLaunching(_ notification: Notification) {
        activateApplication()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // SwiftUI creates the WindowGroup scene after the delegate callback. Re-activate
        // on the next run-loop turn so the initial window cannot remain behind another app.
        scheduleBringMainWindowToFront()
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        // When the app is reopened from the Dock, SwiftUI may create the WindowGroup after
        // the activation callback. Run once more after that scene update.
        scheduleBringMainWindowToFront()
    }

    func applicationShouldHandleReopen(
        _ sender: NSApplication,
        hasVisibleWindows flag: Bool
    ) -> Bool {
        activateApplication()

        if !flag {
            scheduleBringMainWindowToFront()
        }
        return true
    }

    private func scheduleBringMainWindowToFront() {
        DispatchQueue.main.async { [weak self] in
            self?.activateApplication()
            self?.mainWindow?.makeKeyAndOrderFront(nil)
        }
    }

    private func activateApplication() {
        _ = NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    private var mainWindow: NSWindow? {
        NSApp.windows.first { $0.title == "幕语文稿" }
    }
}

