import AppKit

/// Panel yang muncul saat pet diklik. Bisa menerima ketikan (key window)
/// tanpa mengaktifkan app, jadi app lain di belakang tetap aktif.
final class TaskPanel: NSPanel {
    init(contentRect: NSRect) {
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        isFloatingPanel = true
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        // Sembunyi dari screen share/recording. Di macOS 15+ capture berbasis
        // ScreenCaptureKit mengabaikan flag ini, jadi tidak dijamin.
        sharingType = .none
        becomesKeyOnlyIfNeeded = false
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    /// Esc menutup panel.
    override func cancelOperation(_ sender: Any?) {
        orderOut(nil)
    }
}
