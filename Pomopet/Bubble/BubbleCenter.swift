import Foundation

struct BubbleChoice: Identifiable, Equatable {
    let id: String
    let label: String
}

/// Pesan dari agent lebih penting daripada obrolan, jadi tidak boleh tertimpa obrolan.
enum BubblePriority: Int {
    case chatter = 0
    case agent = 1
}

struct BubbleContent: Identifiable {
    let id = UUID()
    let text: String
    var choices: [BubbleChoice] = []
    var priority: BubblePriority = .chatter
    /// Dipanggil saat salah satu pilihan diklik.
    var onChoose: ((BubbleChoice) -> Void)?
}

/// Antrean satu gelembung bicara milik naga (dipakai obrolan dan integrasi agent).
@MainActor
final class BubbleCenter: ObservableObject {
    @Published private(set) var current: BubbleContent?

    /// Setelah selesai mengetik: tanpa pilihan hilang cepat, dengan pilihan ditunggu lebih lama.
    private static let readSeconds: TimeInterval = 5
    private static let answerSeconds: TimeInterval = 20
    private var hideTask: Task<Void, Never>?

    var isShowing: Bool { current != nil }

    func show(_ content: BubbleContent) {
        if let current, current.priority.rawValue > content.priority.rawValue { return }
        hideTask?.cancel()
        current = content
    }

    /// Dipanggil view saat animasi mengetik selesai.
    func typingFinished(_ id: UUID) {
        guard let current, current.id == id else { return }
        let base = current.choices.isEmpty ? Self.readSeconds : Self.answerSeconds
        let seconds = base + Double(current.text.count) * 0.03
        hideTask?.cancel()
        hideTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled else { return }
            self?.dismiss(id)
        }
    }

    func dismiss(_ id: UUID? = nil) {
        guard let current, id == nil || current.id == id else { return }
        hideTask?.cancel()
        self.current = nil
    }

    func choose(_ choice: BubbleChoice, in content: BubbleContent) {
        dismiss(content.id)
        content.onChoose?(choice)
    }
}
