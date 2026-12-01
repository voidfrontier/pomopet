import AppKit
import SwiftUI

@MainActor
final class TaskPanelController: NSObject, NSWindowDelegate {
    static let size = NSSize(width: 300, height: 440)
    private static let gap: CGFloat = 8

    private let store: TaskStore
    private var panel: TaskPanel?

    private let content: AnyView

    init(store: TaskStore, content: AnyView) {
        self.store = store
        self.content = content
        super.init()
    }

    var isShown: Bool { panel?.isVisible ?? false }

    func toggle(nextTo petFrame: NSRect) {
        isShown ? close() : show(nextTo: petFrame)
    }

    func show(nextTo petFrame: NSRect) {
        let p = ensurePanel()
        store.reload()
        p.setFrameOrigin(origin(nextTo: petFrame))
        p.orderFrontRegardless()
        p.makeKey()
        p.invalidateShadow()
    }

    func close() {
        panel?.orderOut(nil)
    }

    // Klik di luar panel (app lain / desktop) membuat panel kehilangan key → tutup.
    func windowDidResignKey(_ notification: Notification) {
        close()
    }

    private func ensurePanel() -> TaskPanel {
        if let panel { return panel }
        let p = TaskPanel(contentRect: NSRect(origin: .zero, size: Self.size))
        let hosting = NSHostingView(rootView: content)
        hosting.sizingOptions = []
        hosting.frame = NSRect(origin: .zero, size: Self.size)
        p.contentView = hosting
        p.delegate = self
        panel = p
        return p
    }

    /// Di kiri pet kalau pet di separuh kanan layar, di kanan kalau sebaliknya.
    /// Sejajar dengan bagian atas pet, dan selalu di dalam layar.
    private func origin(nextTo petFrame: NSRect) -> NSPoint {
        let center = NSPoint(x: petFrame.midX, y: petFrame.midY)
        let screen = NSScreen.screens.first { $0.frame.contains(center) } ?? NSScreen.screens.first
        let vf = screen?.visibleFrame ?? petFrame
        let size = Self.size

        var x = petFrame.midX > vf.midX
            ? petFrame.minX - Self.gap - size.width
            : petFrame.maxX + Self.gap
        var y = petFrame.maxY - size.height

        x = min(max(x, vf.minX), vf.maxX - size.width)
        y = min(max(y, vf.minY), vf.maxY - size.height)
        return NSPoint(x: x, y: y)
    }
}
