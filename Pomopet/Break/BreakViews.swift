import SwiftUI

/// Kartu di tengah atas layar.
struct BreakBannerView: View {
    @EnvironmentObject private var timer: TimerEngine

    var body: some View {
        HStack(spacing: 14) {
            Text(timer.phase == .breakReady ? "☕" : "🙂")
                .font(.system(size: 40))
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.headline)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                HStack(spacing: 8) {
                    if timer.phase == .breakReady {
                        Button("Mulai istirahat") { timer.startBreak() }
                            .buttonStyle(.borderedProminent)
                            .keyboardShortcut(.defaultAction)
                    }
                    Button(timer.phase == .breakReady ? "Lewati" : "Lewati istirahat") { timer.skipBreak() }
                }
                .controlSize(.small)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.pink.opacity(0.6), lineWidth: 2))
    }

    private var title: String {
        if timer.phase == .breakReady {
            return timer.isLongBreak ? "Waktunya istirahat panjang!" : "Waktunya istirahat!"
        }
        return "Istirahat dulu ya, jauhi keyboard"
    }

    private var subtitle: String {
        timer.phase == .breakReady
            ? "Fokus selesai. Istirahat \(Int(timer.phaseDuration / 60)) menit."
            : "Sisa istirahat \(timer.remainingString)"
    }
}

/// Lapisan layar penuh selama menunggu konfirmasi dan selama istirahat.
struct BreakScreenView: View {
    @EnvironmentObject private var timer: TimerEngine
    @State private var shownAt = Date()

    /// Tombol "Lewati" baru aktif setelah beberapa detik, supaya tidak refleks diklik.
    private static let skipDelay: TimeInterval = 10

    var body: some View {
        ZStack {
            Color.black.opacity(0.72)
            VStack(spacing: 18) {
                Text(timer.phase == .breakReady ? "☕" : "😴")
                    .font(.system(size: 80))
                Text(timer.phase == .breakReady
                     ? (timer.isLongBreak ? "Waktunya istirahat panjang" : "Waktunya istirahat")
                     : "Istirahat")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                Text(timer.remainingString)
                    .font(.system(size: 64, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                Text("Berdiri, minum, lihat yang jauh.")
                    .font(.title3)
                    .opacity(0.8)
                HStack(spacing: 12) {
                    if timer.phase == .breakReady {
                        Button("Mulai istirahat") { timer.startBreak() }
                            .buttonStyle(.borderedProminent)
                            .keyboardShortcut(.defaultAction)
                    }
                    TimelineView(.periodic(from: shownAt, by: 1)) { context in
                        let wait = Self.skipDelay - context.date.timeIntervalSince(shownAt)
                        Button(wait > 0 ? "Lewati (\(Int(wait.rounded(.up))))" : "Lewati") {
                            timer.skipBreak()
                        }
                        .disabled(wait > 0)
                    }
                }
                .controlSize(.large)
            }
            .foregroundStyle(.white)
        }
        .ignoresSafeArea()
        .onAppear { shownAt = Date() }
    }
}
