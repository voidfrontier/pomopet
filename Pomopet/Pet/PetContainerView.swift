import AppKit

/// Menangkap semua mouse event di atas pet:
/// - klik vs geser (gerakan < 3 px = klik), termasuk jumlah klik beruntun
/// - "elusan": kursor digerakkan bolak-balik di atas pet tanpa ditekan
final class PetContainerView: NSView {
    /// Parameter: jumlah klik beruntun (1, 2, 3, …).
    var onClick: ((Int) -> Void)?
    var onDragBegan: (() -> Void)?
    var onDragEnded: (() -> Void)?
    var onPetted: (() -> Void)?

    private let dragThreshold: CGFloat = 3
    private var mouseDownScreenPoint: NSPoint = .zero
    private var windowOriginAtMouseDown: NSPoint = .zero
    private var isDragging = false

    // Deteksi elusan: hitung pergantian arah horizontal dalam jendela waktu singkat.
    private static let petReversals = 4
    private static let petWindow: TimeInterval = 1.5
    private var lastMouseX: CGFloat?
    private var lastDirection = 0
    private var reversals: [Date] = []
    private var trackingArea: NSTrackingArea?

    init(frame: NSRect, content: NSView) {
        super.init(frame: frame)
        content.frame = bounds
        content.autoresizingMask = [.width, .height]
        addSubview(content)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) tidak dipakai") }

    // Semua klik di area pet ditangani view ini, bukan view SwiftUI di dalamnya.
    override func hitTest(_ point: NSPoint) -> NSView? {
        frame.contains(point) ? self : nil
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    // MARK: - Klik & geser

    override func mouseDown(with event: NSEvent) {
        guard let window else { return }
        mouseDownScreenPoint = NSEvent.mouseLocation
        windowOriginAtMouseDown = window.frame.origin
        isDragging = false
    }

    override func mouseDragged(with event: NSEvent) {
        guard let window else { return }
        let p = NSEvent.mouseLocation
        let dx = p.x - mouseDownScreenPoint.x
        let dy = p.y - mouseDownScreenPoint.y
        if !isDragging {
            if hypot(dx, dy) < dragThreshold { return }
            isDragging = true
            onDragBegan?()
        }
        window.setFrameOrigin(NSPoint(x: windowOriginAtMouseDown.x + dx,
                                      y: windowOriginAtMouseDown.y + dy))
    }

    override func mouseUp(with event: NSEvent) {
        if isDragging {
            onDragEnded?()
        } else {
            onClick?(max(1, event.clickCount))
        }
        isDragging = false
    }

    // MARK: - Elusan

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let trackingArea { removeTrackingArea(trackingArea) }
        let area = NSTrackingArea(rect: bounds,
                                  options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                                  owner: self,
                                  userInfo: nil)
        addTrackingArea(area)
        trackingArea = area
    }

    override func mouseMoved(with event: NSEvent) {
        let x = NSEvent.mouseLocation.x
        defer { lastMouseX = x }
        guard let last = lastMouseX else { return }
        let dx = x - last
        guard abs(dx) >= 2 else { return }

        let direction = dx > 0 ? 1 : -1
        if lastDirection != 0 && direction != lastDirection {
            let now = Date()
            reversals.append(now)
            reversals.removeAll { now.timeIntervalSince($0) > Self.petWindow }
            if reversals.count >= Self.petReversals {
                reversals.removeAll()
                onPetted?()
            }
        }
        lastDirection = direction
    }

    override func mouseExited(with event: NSEvent) {
        lastMouseX = nil
        lastDirection = 0
        reversals.removeAll()
    }
}
