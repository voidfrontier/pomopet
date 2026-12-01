import SwiftUI

@MainActor
final class PetViewModel: ObservableObject {
    @Published var bouncing = false

    /// Placeholder reaksi saat pet diklik (langkah 2 akan membuka panel).
    func poke() {
        bouncing = true
        Task {
            try? await Task.sleep(for: .milliseconds(150))
            bouncing = false
        }
    }
}

/// Pet placeholder. Sprite naga asli menyusul di langkah 7.
struct PetView: View {
    @ObservedObject var model: PetViewModel

    var body: some View {
        ZStack {
            Circle()
                .fill(LinearGradient(colors: [Color(red: 0.55, green: 0.85, blue: 0.6),
                                              Color(red: 0.25, green: 0.6, blue: 0.45)],
                                     startPoint: .top, endPoint: .bottom))
                .overlay(Circle().stroke(.white.opacity(0.7), lineWidth: 2))
            Text("🥚")
                .font(.system(size: 30))
        }
        .padding(6)
        .scaleEffect(model.bouncing ? 1.15 : 1.0)
        .animation(.spring(response: 0.25, dampingFraction: 0.4), value: model.bouncing)
        .frame(width: PetWindowController.petSize.width,
               height: PetWindowController.petSize.height)
    }
}
