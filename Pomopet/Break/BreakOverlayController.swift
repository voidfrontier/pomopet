import AppKit
import Combine
import SwiftUI

/// Peringatan istirahat yang sulit dilewatkan.
///
/// - Banner (default): kartu di tengah atas layar saat fokus selesai, tetap tampil sampai
///   "Mulai istirahat" / "Lewati" diklik. Saat istirahat berjalan, banner muncul lagi
///   sebentar setiap kali pengguna ditegur karena masih bekerja.
/// - Layar penuh: lapisan gelap di semua layar selama menunggu konfirmasi dan selama istirahat.
@MainActor
final class BreakOverlayController {
    private let timer: TimerEngine
    private let settings: AppSettings
    private var banner: NSPanel?
    private var fullscreen: [NSPanel] = []
    private var flashTask: Task<Void, Never>?
    private var cancellables = Set<AnyCancellable>()

    private static let bannerSize = NSSize(width: 400, height: 116)
    private static let flashSeconds: TimeInterval = 5

    init(timer: TimerEngine, settings: AppSettings) {
        self.timer = timer
        self.settings = settings

        Publishers.CombineLatest(timer.$phase, settings.$breakAlertStyle)
            .sink { [weak self] phase, style in self?.update(phase: phase, style: style) }
            .store(in: &cancellables)

        timer.breakNag
            .sink { [weak self] _ in self?.flashBanner() }
            .store(in: &cancellables)
    }

    private func update(phase: TimerPhase, style: BreakAlertStyle) {
        flashTask?.cancel()
        switch (phase, style) {
        case (.breakReady, .banner):
            hideFullscreen()
            showBanner()
        case (.breakReady, .fullscreen), (.breakTime, .fullscreen):
            hideBanner()
            showFullscreen()
        default:
            hideBanner()
            hideFullscreen()
        }
    }

    /// Teguran saat istirahat: tampilkan banner sebentar (mode banner saja).
    private func flashBanner() {
        guard settings.breakAlertStyle == .banner, timer.phase == .breakTime else { return }
        showBanner()
        flashTask?.cancel()
        flashTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(Self.flashSeconds))
            guard !Task.isCancelled, let self, self.timer.phase == .breakTime else { return }
            self.hideBanner()
        }
    }

    // MARK: - Banner

    private func showBanner() {
        let size = Self.bannerSize
        let screen = Self.screenWithMouse()
        let vf = screen.visibleFrame
        let frame = NSRect(x: vf.midX - size.width / 2, y: vf.maxY - size.height - 12,
                           width: size.width, height: size.height)
        if banner == nil {
            let view = BreakBannerView().environmentObject(timer)
            banner = Self.makePanel(frame: frame, content: AnyView(view), shadow: true)
        }
        banner?.setFrame(frame, display: true)
        banner?.orderFrontRegardless()
    }

    private func hideBanner() {
        banner?.orderOut(nil)
    }

    // MARK: - Layar penuh

    private func showFullscreen() {
        guard fullscreen.isEmpty else { return }
        fullscreen = NSScreen.screens.map { screen in
            let view = BreakScreenView().environmentObject(timer)
            let panel = Self.makePanel(frame: screen.frame, content: AnyView(view), shadow: false)
            panel.orderFrontRegardless()
            return panel
        }
    }

    private func hideFullscreen() {
        fullscreen.forEach { $0.orderOut(nil) }
        fullscreen.removeAll()
    }

    // MARK: - Helpers

    private static func screenWithMouse() -> NSScreen {
        let mouse = NSEvent.mouseLocation
        return NSScreen.screens.first { $0.frame.contains(mouse) } ?? NSScreen.screens.first ?? NSScreen.main!
    }

    private static func makePanel(frame: NSRect, content: AnyView, shadow: Bool) -> NSPanel {
        let panel = NSPanel(contentRect: frame,
                            styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered,
                            defer: false)
        // Di atas pet dan panel task.
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1)
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = shadow
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.animationBehavior = .utilityWindow
        let hosting = FirstMouseHostingView(rootView: content)
        hosting.sizingOptions = []
        hosting.frame = NSRect(origin: .zero, size: frame.size)
        hosting.autoresizingMask = [.width, .height]
        panel.contentView = hosting
        return panel
    }
}

/// Tombol bisa langsung diklik walau app tidak aktif.
final class FirstMouseHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
