import SwiftUI

/// Gelembung bergaya pixel art dengan animasi mengetik.
struct PixelBubbleView: View {
    let content: BubbleContent
    /// false = tampilkan langsung semua (dipakai untuk mengukur ukuran panel).
    var animate = true
    var charactersPerSecond: Double = 30
    var onTypingFinished: () -> Void = {}
    var onTap: () -> Void = {}
    var onChoose: (BubbleChoice) -> Void = { _ in }
    var onBlip: () -> Void = {}

    @State private var visible = 0

    static let ink = Color(red: 44 / 255, green: 32 / 255, blue: 60 / 255)
    static let paper = Color(red: 1.0, green: 0.97, blue: 0.9)

    private var characters: [Character] { Array(content.text) }
    private var typed: Bool { !animate || visible >= characters.count }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack(alignment: .topLeading) {
                // Teks penuh tak terlihat menjaga ukuran tetap selama mengetik.
                bubbleText(content.text).opacity(0)
                bubbleText(String(characters.prefix(animate ? visible : characters.count)))
            }
            if !content.choices.isEmpty {
                HStack(spacing: 4) {
                    ForEach(content.choices) { choice in
                        Button(choice.label) { onChoose(choice) }
                            .buttonStyle(PixelButtonStyle())
                    }
                }
                .opacity(typed ? 1 : 0)
                .allowsHitTesting(typed)
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 7)
        .background(PixelFrame(step: 3).fill(Self.paper))
        .overlay(PixelFrame(step: 3).stroke(Self.ink, lineWidth: 2))
        .contentShape(Rectangle())
        .onTapGesture { onTap() }
        .task(id: content.id) {
            guard animate else { return }
            visible = 0
            let delay = 1.0 / max(1, charactersPerSecond)
            for i in 1...max(1, characters.count) {
                try? await Task.sleep(for: .seconds(delay))
                if Task.isCancelled { return }
                visible = i
                if i % 2 == 0, i <= characters.count, !characters[i - 1].isWhitespace {
                    onBlip()
                }
            }
            onTypingFinished()
        }
    }

    private func bubbleText(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .bold, design: .monospaced))
            .foregroundStyle(Self.ink)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Persegi dengan sudut "bergerigi" ala pixel art.
struct PixelFrame: Shape {
    var step: CGFloat = 3

    func path(in rect: CGRect) -> Path {
        let s = step
        var p = Path()
        p.move(to: CGPoint(x: rect.minX + 2 * s, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX - 2 * s, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX - 2 * s, y: rect.minY + s))
        p.addLine(to: CGPoint(x: rect.maxX - s, y: rect.minY + s))
        p.addLine(to: CGPoint(x: rect.maxX - s, y: rect.minY + 2 * s))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + 2 * s))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - 2 * s))
        p.addLine(to: CGPoint(x: rect.maxX - s, y: rect.maxY - 2 * s))
        p.addLine(to: CGPoint(x: rect.maxX - s, y: rect.maxY - s))
        p.addLine(to: CGPoint(x: rect.maxX - 2 * s, y: rect.maxY - s))
        p.addLine(to: CGPoint(x: rect.maxX - 2 * s, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX + 2 * s, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX + 2 * s, y: rect.maxY - s))
        p.addLine(to: CGPoint(x: rect.minX + s, y: rect.maxY - s))
        p.addLine(to: CGPoint(x: rect.minX + s, y: rect.maxY - 2 * s))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - 2 * s))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + 2 * s))
        p.addLine(to: CGPoint(x: rect.minX + s, y: rect.minY + 2 * s))
        p.addLine(to: CGPoint(x: rect.minX + s, y: rect.minY + s))
        p.addLine(to: CGPoint(x: rect.minX + 2 * s, y: rect.minY + s))
        p.closeSubpath()
        return p
    }
}

struct PixelButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 10, weight: .bold, design: .monospaced))
            .foregroundStyle(PixelBubbleView.ink)
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(PixelFrame(step: 2).fill(configuration.isPressed
                ? Color(red: 1.0, green: 0.85, blue: 0.6)
                : Color(red: 1.0, green: 0.92, blue: 0.75)))
            .overlay(PixelFrame(step: 2).stroke(PixelBubbleView.ink, lineWidth: 1.5))
    }
}
