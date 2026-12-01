import AppKit

/// Menangkap semua mouse event di atas pet dan membedakan klik vs geser.
final class PetContainerView: NSView {
    var onClick: (() -> Void)?
    var onDragBegan: (() -> Void)?
    var onDragEnded: (() -> Void)?

    private let dragThreshold: CGFloat = 3
    private var mouseDownScreenPoint: NSPoint = .zero
    private var windowOriginAtMouseDown: NSPoint = .zero
    private var isDragging = false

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
            onClick?()
        }
        isDragging = false
    }
}
