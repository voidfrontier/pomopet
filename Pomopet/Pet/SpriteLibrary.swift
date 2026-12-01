import CoreGraphics
import Foundation
import ImageIO

/// Memuat sprite sheet `dragon_<tahap>_<mood>.png` (frame 32×32 berjejer horizontal)
/// dari bundle dan memotongnya per frame.
@MainActor
enum SpriteLibrary {
    static let frameSize = 32
    private static var cache: [String: [CGImage]] = [:]

    static func frames(stage: PetStage, mood: PetMood) -> [CGImage] {
        let name = "dragon_\(stage.key)_\(mood.rawValue)"
        if let cached = cache[name] { return cached }

        guard let url = Bundle.main.url(forResource: name, withExtension: "png"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let sheet = CGImageSourceCreateImageAtIndex(source, 0, nil)
        else {
            print("[Pomopet] sprite tidak ditemukan: \(name).png")
            cache[name] = []
            return []
        }

        let count = max(1, sheet.width / frameSize)
        let frames = (0..<count).compactMap { i in
            sheet.cropping(to: CGRect(x: i * frameSize, y: 0, width: frameSize, height: frameSize))
        }
        cache[name] = frames
        return frames
    }
}
