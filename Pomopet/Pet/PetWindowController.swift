import AppKit
import SwiftUI

@MainActor
final class PetWindowController: NSObject, ObservableObject {
    static let petSize = NSSize(width: 64, height: 64)
    private static let snapDistance: CGFloat = 24

    @Published private(set) var isVisible = false

    let model = PetViewModel()
    let brain: PetBrain
    private let timer: TimerEngine
    private let settings: AppSettings
    private var panel: PetPanel?

    init(brain: PetBrain, timer: TimerEngine, settings: AppSettings) {
        self.brain = brain
        self.timer = timer
        self.settings = settings
        super.init()
    }

    /// Pet diklik (tanpa digeser). Parameter: frame pet di layar.
    var onPetClick: ((NSRect) -> Void)?
    /// Pet mulai digeser atau disembunyikan.
    var onPetMovedOrHidden: (() -> Void)?

    // MARK: - Public

    func show() {
        ensurePanel().orderFrontRegardless()
        isVisible = true
    }

    func hide() {
        panel?.orderOut(nil)
        isVisible = false
        onPetMovedOrHidden?()
    }

    func toggle() {
        isVisible ? hide() : show()
    }

    func resetPosition() {
        onPetMovedOrHidden?()
        PetPositionStore.clear()
        guard let panel else { return }
        panel.setFrame(NSRect(origin: defaultOrigin(), size: Self.petSize), display: true, animate: true)
        savePosition()
    }

    // MARK: - Setup

    private func ensurePanel() -> PetPanel {
        if let panel { return panel }

        let p = PetPanel(contentRect: NSRect(origin: restoredOrigin(), size: Self.petSize))

        let hosting = NSHostingView(rootView: PetView(model: model, brain: brain, timer: timer, settings: settings))
        hosting.sizingOptions = []
        let container = PetContainerView(frame: NSRect(origin: .zero, size: Self.petSize), content: hosting)
        container.onClick = { [weak self, weak p] in
            guard let self, let p else { return }
            self.model.poke()
            self.onPetClick?(p.frame)
        }
        container.onDragBegan = { [weak self] in self?.onPetMovedOrHidden?() }
        container.onDragEnded = { [weak self] in self?.finishDrag() }
        p.contentView = container

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screenParametersChanged),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )

        panel = p
        return p
    }

    // MARK: - Drag & snap

    private func finishDrag() {
        guard let panel else { return }
        let target = snapped(panel.frame)
        if target.origin != panel.frame.origin {
            panel.setFrame(target, display: true, animate: true)
        }
        savePosition()
    }

    /// Jaga pet tetap di dalam area layar, lalu tempelkan ke pinggir kalau dekat.
    private func snapped(_ frame: NSRect) -> NSRect {
        let vf = screen(for: frame).visibleFrame
        var f = frame
        f.origin.x = min(max(f.minX, vf.minX), vf.maxX - f.width)
        f.origin.y = min(max(f.minY, vf.minY), vf.maxY - f.height)

        if f.minX - vf.minX < Self.snapDistance {
            f.origin.x = vf.minX
        } else if vf.maxX - f.maxX < Self.snapDistance {
            f.origin.x = vf.maxX - f.width
        }
        if f.minY - vf.minY < Self.snapDistance {
            f.origin.y = vf.minY
        } else if vf.maxY - f.maxY < Self.snapDistance {
            f.origin.y = vf.maxY - f.height
        }
        return f
    }

    private func screen(for frame: NSRect) -> NSScreen {
        let center = NSPoint(x: frame.midX, y: frame.midY)
        if let s = NSScreen.screens.first(where: { $0.frame.contains(center) }) { return s }
        let best = NSScreen.screens.max { a, b in
            area(a.frame.intersection(frame)) < area(b.frame.intersection(frame))
        }
        if let best, area(best.frame.intersection(frame)) > 0 { return best }
        return primaryScreen
    }

    private func area(_ r: NSRect) -> CGFloat { r.isNull ? 0 : r.width * r.height }

    private var primaryScreen: NSScreen {
        NSScreen.screens.first ?? NSScreen.main!
    }

    // MARK: - Persistence

    private func savePosition() {
        guard let panel else { return }
        let s = screen(for: panel.frame)
        guard let uuid = s.displayUUID else { return }
        PetPositionStore.save(SavedPetPosition(
            displayUUID: uuid,
            offsetX: panel.frame.minX - s.frame.minX,
            offsetY: panel.frame.minY - s.frame.minY
        ))
    }

    /// Posisi tersimpan kalau layarnya masih ada; kalau tidak, posisi default di layar utama.
    private func restoredOrigin() -> NSPoint {
        guard let saved = PetPositionStore.load(),
              let s = NSScreen.screens.first(where: { $0.displayUUID == saved.displayUUID })
        else { return defaultOrigin() }

        let origin = NSPoint(x: s.frame.minX + saved.offsetX, y: s.frame.minY + saved.offsetY)
        return snapped(NSRect(origin: origin, size: Self.petSize)).origin
    }

    private func defaultOrigin() -> NSPoint {
        let vf = primaryScreen.visibleFrame
        return NSPoint(x: vf.maxX - Self.petSize.width, y: vf.minY + vf.height * 0.25)
    }

    /// Monitor dicabut/dicolok atau resolusi berubah: hitung ulang posisi.
    /// Posisi tersimpan tidak ditimpa, jadi pet kembali saat monitornya dicolok lagi.
    @objc private func screenParametersChanged() {
        guard let panel else { return }
        onPetMovedOrHidden?()
        panel.setFrameOrigin(restoredOrigin())
    }
}
