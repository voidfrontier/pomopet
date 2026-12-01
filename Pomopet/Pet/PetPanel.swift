import AppKit

/// Jendela pet: tanpa border, transparan, floating di atas semua app
/// (termasuk app fullscreen), ikut ke semua Space, dan tidak mengaktifkan app.
final class PetPanel: NSPanel {
    init(contentRect: NSRect) {
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        isFloatingPanel = true
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        hidesOnDeactivate = false
        isMovable = false // digeser manual oleh PetContainerView
        isReleasedWhenClosed = false
        // Sembunyi dari screen share/recording. Di macOS 15+ capture berbasis
        // ScreenCaptureKit mengabaikan flag ini, jadi tidak dijamin.
        sharingType = .none
        animationBehavior = .none
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}
