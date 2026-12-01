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

/// Naga pixel art: sprite 32×32 di-scale 2× tanpa interpolasi supaya tetap tajam.
struct PetView: View {
    @ObservedObject var model: PetViewModel
    @ObservedObject var brain: PetBrain

    var body: some View {
        let frames = SpriteLibrary.frames(stage: brain.displayStage, mood: brain.displayMood)
        let duration = brain.displayMood.frameDuration

        ZStack {
            // Hampir transparan: supaya area kosong di sekitar sprite tetap bisa diklik/digeser.
            Circle().fill(Color.white.opacity(0.01))

            if frames.isEmpty {
                Text(brain.displayStage == .egg ? "🥚" : "🐲")
                    .font(.system(size: 36))
            } else {
                TimelineView(.periodic(from: .now, by: duration)) { context in
                    let index = Int(context.date.timeIntervalSinceReferenceDate / duration) % frames.count
                    Image(decorative: frames[index], scale: 1)
                        .resizable()
                        .interpolation(.none)
                        .aspectRatio(contentMode: .fit)
                }
            }
        }
        .scaleEffect(model.bouncing ? 1.1 : 1.0, anchor: .bottom)
        .animation(.spring(response: 0.25, dampingFraction: 0.4), value: model.bouncing)
        .frame(width: PetWindowController.petSize.width,
               height: PetWindowController.petSize.height)
    }
}
