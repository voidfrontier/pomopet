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
    private let agents: AgentHub
    private var panel: PetPanel?

    /// Frame pet di layar saat terlihat (untuk gelembung bicara).
    var petFrame: NSRect? {
        guard let panel, panel.isVisible else { return nil }
        return panel.frame
    }

    // Jalan-jalan
    private var wanderTask: Task<Void, Never>?
    private var isWalking = false
    private var walkHome: NSPoint?

    init(brain: PetBrain, timer: TimerEngine, settings: AppSettings, agents: AgentHub) {
        self.brain = brain
        self.timer = timer
        self.settings = settings
        self.agents = agents
        super.init()
    }

    /// Pet diklik (tanpa digeser). Parameter: frame pet di layar.
    var onPetClick: ((NSRect) -> Void)?
    /// Pet mulai digeser atau disembunyikan.
    var onPetMovedOrHidden: (() -> Void)?
    /// Syarat tambahan dari luar untuk jalan-jalan (mis. panel task tertutup).
    var canWander: (() -> Bool)?

    // MARK: - Public

    func show() {
        ensurePanel().orderFrontRegardless()
        isVisible = true
        startWandering()
    }

    func hide() {
        stopWalk(returnHome: true)
        panel?.orderOut(nil)
        isVisible = false
        onPetMovedOrHidden?()
    }

    func toggle() {
        isVisible ? hide() : show()
    }

    func resetPosition() {
        stopWalk(returnHome: false)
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

        let hosting = NSHostingView(rootView: PetView(model: model, brain: brain, timer: timer, settings: settings, agents: agents))
        hosting.sizingOptions = []
        let container = PetContainerView(frame: NSRect(origin: .zero, size: Self.petSize), content: hosting)
        container.onClick = { [weak self] count in self?.handleClick(count: count) }
        container.onPetted = { [weak self] in self?.brain.pet() }
        container.onDragBegan = { [weak self] in
            self?.stopWalk(returnHome: false)
            self?.onPetMovedOrHidden?()
        }
        container.onDragEnded = { [weak self] in self?.finishDrag() }
        p.contentView = container
        p.acceptsMouseMovedEvents = true

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screenParametersChanged),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )

        panel = p
        return p
    }

    // MARK: - Klik

    /// 1× klik: buka/tutup panel. 3× klik cepat: berputar + bersin api
    /// (panel dikembalikan ke keadaan sebelum klik pertama).
    private func handleClick(count: Int) {
        guard let panel else { return }
        stopWalk(returnHome: true)
        switch count {
        case 1:
            model.poke()
            onPetClick?(panel.frame)
        case 3:
            onPetClick?(panel.frame)
            model.spin()
            brain.sneeze()
        default:
            break
        }
    }

    // MARK: - Jalan-jalan

    private func startWandering() {
        guard wanderTask == nil else { return }
        wanderTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(Double.random(in: 90...240)))
                guard let self else { return }
                await self.wander()
            }
        }
    }

    /// Jalan beberapa langkah menyusuri pinggir layar, berhenti sebentar, lalu pulang.
    private func wander() async {
        guard settings.petWanders, isVisible, !isWalking, let panel,
              brain.canWander, canWander?() ?? true else { return }

        let home = panel.frame.origin
        let vf = screen(for: panel.frame).visibleFrame
        let distance = CGFloat.random(in: 40...110)
        var direction: CGFloat = Bool.random() ? 1 : -1
        if home.x + direction * distance < vf.minX
            || home.x + Self.petSize.width + direction * distance > vf.maxX {
            direction = -direction
        }
        let targetX = min(max(home.x + direction * distance, vf.minX), vf.maxX - Self.petSize.width)

        isWalking = true
        walkHome = home
        brain.setWalking(true)

        if await walk(toX: targetX) {
            try? await Task.sleep(for: .seconds(1.2))
            if isWalking { _ = await walk(toX: home.x) }
        }
        stopWalk(returnHome: true)
    }

    private func walk(toX targetX: CGFloat) async -> Bool {
        guard let panel else { return false }
        model.facingLeft = targetX < panel.frame.minX
        let speed: CGFloat = 30 // pt per detik
        let tick = 1.0 / 30
        while isWalking && brain.mood == .walk {
            let current = panel.frame.origin
            let remaining = targetX - current.x
            if abs(remaining) < 1 {
                panel.setFrameOrigin(NSPoint(x: targetX, y: current.y))
                return true
            }
            let step = min(abs(remaining), speed * tick) * (remaining > 0 ? 1 : -1)
            panel.setFrameOrigin(NSPoint(x: current.x + step, y: current.y))
            try? await Task.sleep(for: .milliseconds(33))
        }
        return false
    }

    /// Hentikan jalan-jalan. `returnHome`: kembalikan pet ke posisi sebelum jalan
    /// (tidak dipakai saat digeser, karena posisi baru ditentukan pengguna).
    private func stopWalk(returnHome: Bool) {
        guard isWalking else { return }
        isWalking = false
        if returnHome, let home = walkHome, let panel {
            panel.setFrameOrigin(home)
        }
        walkHome = nil
        model.facingLeft = false
        brain.setWalking(false)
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
