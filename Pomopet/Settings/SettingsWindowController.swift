import AppKit
import SwiftUI

/// Jendela Settings biasa. App ini LSUIElement (tanpa Dock), jadi app
/// diaktifkan dulu supaya jendelanya muncul di depan.
@MainActor
final class SettingsWindowController {
    private let content: AnyView
    private var window: NSWindow?

    init(content: AnyView) {
        self.content = content
    }

    func show() {
        if window == nil {
            let hosting = NSHostingController(rootView: content)
            let w = NSWindow(contentViewController: hosting)
            w.title = "Pengaturan Pomopet"
            w.styleMask = [.titled, .closable]
            w.isReleasedWhenClosed = false
            w.center()
            window = w
        }
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }
}
