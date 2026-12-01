import AppKit
import Combine
import SwiftUI

/// Jendela gelembung bicara di atas pet (atau di bawah kalau mentok atas layar).
/// Mengikuti pet saat berjalan atau digeser.
@MainActor
final class BubbleController {
    private let center: BubbleCenter
    private let sound: SoundPlayer
    private let petFrame: () -> NSRect?
    private var panel: NSPanel?
    private var size = NSSize(width: 230, height: 50)
    private var followCancellable: AnyCancellable?
    private var cancellables = Set<AnyCancellable>()

    private static let width: CGFloat = 230

    init(center: BubbleCenter, sound: SoundPlayer, petFrame: @escaping () -> NSRect?) {
        self.center = center
        self.sound = sound
        self.petFrame = petFrame
        center.$current
            .sink { [weak self] content in self?.show(content) }
            .store(in: &cancellables)
    }

    private func show(_ content: BubbleContent?) {
        guard let content, petFrame() != nil else {
            hide()
            return
        }
        let p = panel ?? makePanel()
        panel = p

        // Ukur dengan teks penuh supaya panel tidak berubah ukuran saat mengetik.
        let measure = NSHostingView(rootView: PixelBubbleView(content: content, animate: false)
            .frame(width: Self.width))
        size = NSSize(width: Self.width, height: ceil(measure.fittingSize.height))

        let view = PixelBubbleView(
            content: content,
            onTypingFinished: { [weak self] in self?.center.typingFinished(content.id) },
            onTap: { [weak self] in self?.center.dismiss(content.id) },
            onChoose: { [weak self] choice in self?.center.choose(choice, in: content) },
            onBlip: { [weak self] in self?.sound.blip() }
        )
        .frame(width: Self.width)
        let hosting = FirstMouseHostingView(rootView: AnyView(view))
        hosting.sizingOptions = []
        p.contentView = hosting
        reposition()
        p.orderFrontRegardless()

        // Ikuti pet (jalan-jalan / digeser) selama gelembung tampil.
        followCancellable = Timer.publish(every: 1.0 / 30, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in self?.reposition() }
    }

    private func hide() {
        followCancellable = nil
        panel?.orderOut(nil)
    }

    private func reposition() {
        guard let panel else { return }
        guard let pet = petFrame() else {
            hide()
            return
        }
        let screen = NSScreen.screens.first { $0.frame.contains(NSPoint(x: pet.midX, y: pet.midY)) }
            ?? NSScreen.screens.first
        let vf = screen?.visibleFrame ?? pet
        var x = pet.midX - size.width / 2
        var y = pet.maxY + 2
        if y + size.height > vf.maxY { y = pet.minY - size.height - 2 }
        x = min(max(x, vf.minX), vf.maxX - size.width)
        y = min(max(y, vf.minY), vf.maxY - size.height)
        let frame = NSRect(x: x, y: y, width: size.width, height: size.height)
        if panel.frame != frame { panel.setFrame(frame, display: true) }
    }

    private func makePanel() -> NSPanel {
        let p = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                        backing: .buffered, defer: false)
        p.level = .floating
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = false
        p.hidesOnDeactivate = false
        p.isReleasedWhenClosed = false
        p.sharingType = .none
        return p
    }
}
