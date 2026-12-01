import SwiftUI

@MainActor
final class PetViewModel: ObservableObject {
    @Published var bouncing = false

    /// Reaksi kecil saat pet diklik.
    func poke() {
        bouncing = true
        Task {
            try? await Task.sleep(for: .milliseconds(150))
            bouncing = false
        }
    }
}

/// Pet placeholder (emoji). Diganti sprite di langkah 7.
struct PetView: View {
    @ObservedObject var model: PetViewModel
    @ObservedObject var brain: PetBrain

    var body: some View {
        ZStack {
            Circle()
                .fill(LinearGradient(colors: [Color(red: 0.55, green: 0.85, blue: 0.6),
                                              Color(red: 0.25, green: 0.6, blue: 0.45)],
                                     startPoint: .top, endPoint: .bottom))
                .overlay(Circle().stroke(.white.opacity(0.7), lineWidth: 2))
            Text(stageEmoji)
                .font(.system(size: 30))
            Text(moodEmoji)
                .font(.system(size: 14))
                .offset(x: 18, y: -18)
        }
        .padding(6)
        .scaleEffect(model.bouncing ? 1.15 : 1.0)
        .animation(.spring(response: 0.25, dampingFraction: 0.4), value: model.bouncing)
        .frame(width: PetWindowController.petSize.width,
               height: PetWindowController.petSize.height)
    }

    private var stageEmoji: String {
        switch brain.stage {
        case .egg: return "🥚"
        case .baby: return "🐣"
        case .teen: return "🐲"
        }
    }

    private var moodEmoji: String {
        switch brain.mood {
        case .idle: return ""
        case .focus: return "🔥"
        case .sleep: return "💤"
        case .happy: return "✨"
        case .sad: return "💧"
        }
    }
}
