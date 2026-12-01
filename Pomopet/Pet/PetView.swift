import SwiftUI

@MainActor
final class PetViewModel: ObservableObject {
    @Published var bouncing = false
    /// Menghadap kiri saat jalan ke kiri (sprite dicerminkan).
    @Published var facingLeft = false
    /// Sudut putar (derajat) untuk animasi klik 3×.
    @Published var spinAngle: Double = 0

    func spin() {
        withAnimation(.easeInOut(duration: 0.6)) {
            spinAngle += 360
        }
    }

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
    @ObservedObject var timer: TimerEngine
    @ObservedObject var settings: AppSettings
    @ObservedObject var agents: AgentHub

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
                    // Mulai dari frame pertama setiap mood berganti.
                    let elapsed = max(0, context.date.timeIntervalSince(brain.moodChangedAt))
                    let index = Int(elapsed / duration) % frames.count
                    Image(decorative: frames[index], scale: 1)
                        .resizable()
                        .interpolation(.none)
                        .aspectRatio(contentMode: .fit)
                        .scaleEffect(x: model.facingLeft ? -1 : 1, y: 1)
                }
            }
        }
        .rotation3DEffect(.degrees(model.spinAngle), axis: (x: 0, y: 1, z: 0))
        .scaleEffect(model.bouncing ? 1.1 : 1.0, anchor: .bottom)
        .animation(.spring(response: 0.25, dampingFraction: 0.4), value: model.bouncing)
        .overlay(alignment: .bottom) { countdownBadge }
        .overlay(alignment: .topLeading) { agentBadge }
        .frame(width: PetWindowController.petSize.width,
               height: PetWindowController.petSize.height)
    }

    /// Sisa waktu di bawah pet, hanya saat timer berjalan.
    @ViewBuilder
    private var countdownBadge: some View {
        if settings.showTimerUnderPet && timer.phase != .idle {
            Text(timer.remainingString)
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.white)
                .padding(.horizontal, 5)
                .padding(.vertical, 1)
                .background(Capsule().fill(badgeColor.opacity(0.9)))
                .overlay(Capsule().stroke(.white.opacity(0.6), lineWidth: 0.5))
        }
    }

    /// Status agent coding: roda gigi berputar = bekerja, tangan = menunggu input.
    @ViewBuilder
    private var agentBadge: some View {
        if let state = agents.summary {
            TimelineView(.animation(minimumInterval: 1.0 / 20, paused: state != .working)) { context in
                let angle = state == .working
                    ? context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 2) * 180
                    : 0
                Image(systemName: state == .waiting ? "hand.raised.fill" : "gearshape.fill")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.white)
                    .rotationEffect(.degrees(angle))
                    .frame(width: 16, height: 16)
                    .background(Circle().fill(state == .waiting ? Color.orange : Color.indigo))
                    .overlay(Circle().stroke(.white.opacity(0.8), lineWidth: 1))
            }
            .help(state == .waiting ? "Agent menunggu input" : "Agent sedang bekerja")
        }
    }

    private var badgeColor: Color {
        if timer.phase == .breakReady { return .pink }
        if timer.isPaused { return .gray }
        return timer.phase == .focus ? .orange : .teal
    }
}
