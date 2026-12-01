import AppKit
import Combine
import SwiftUI

/// Gelembung bicara di atas (atau di bawah) pet, untuk pesan dari agent.
@MainActor
final class SpeechBubbleController {
    private let hub: AgentHub
    private let petFrame: () -> NSRect?
    private var panel: NSPanel?
    private var cancellables = Set<AnyCancellable>()

    private static let size = NSSize(width: 230, height: 54)

    init(hub: AgentHub, petFrame: @escaping () -> NSRect?) {
        self.hub = hub
        self.petFrame = petFrame
        hub.$bubble
            .sink { [weak self] bubble in self?.show(bubble) }
            .store(in: &cancellables)
    }

    private func show(_ bubble: SpeechBubble?) {
        guard let bubble, let pet = petFrame() else {
            panel?.orderOut(nil)
            return
        }
        let size = Self.size
        let screen = NSScreen.screens.first { $0.frame.contains(NSPoint(x: pet.midX, y: pet.midY)) }
            ?? NSScreen.screens.first
        let vf = screen?.visibleFrame ?? pet
        var x = pet.midX - size.width / 2
        var y = pet.maxY + 2
        if y + size.height > vf.maxY { y = pet.minY - size.height - 2 }
        x = min(max(x, vf.minX), vf.maxX - size.width)
        y = min(max(y, vf.minY), vf.maxY - size.height)

        let p = panel ?? makePanel()
        panel = p
        p.contentView = NSHostingView(rootView: SpeechBubbleView(text: bubble.text))
        p.setFrame(NSRect(x: x, y: y, width: size.width, height: size.height), display: true)
        p.orderFrontRegardless()
    }

    private func makePanel() -> NSPanel {
        let p = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                        backing: .buffered, defer: false)
        p.level = .floating
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = false
        p.ignoresMouseEvents = true
        p.isReleasedWhenClosed = false
        p.sharingType = .none
        return p
    }
}

private struct SpeechBubbleView: View {
    let text: String

    var body: some View {
        VStack {
            Spacer(minLength: 0)
            Text(text)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.secondary.opacity(0.3), lineWidth: 1))
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
