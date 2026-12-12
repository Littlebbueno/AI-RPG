import SwiftUI

extension Color {
    /// SwiftUI colour for a sprite pixel.
    init(_ pixel: PixelColor) {
        self.init(red: Double(pixel.red) / 255, green: Double(pixel.green) / 255, blue: Double(pixel.blue) / 255)
    }
}

/// Draws a `PixelSprite` with hard square pixels (one filled rect per pixel, no smoothing).
/// Decorative by default; add an accessibility label when it carries meaning.
struct PixelSpriteView: View {
    let sprite: PixelSprite
    var pixelSize: CGFloat = AIRPGTheme.PixelScale.sprite

    init(sprite: PixelSprite, pixelSize: CGFloat = AIRPGTheme.PixelScale.sprite) {
        self.sprite = sprite
        self.pixelSize = pixelSize
    }

    var body: some View {
        let sprite = self.sprite
        let p = max(1, pixelSize.rounded(.down))
        Canvas(rendersAsynchronously: false) { context, _ in
            for y in 0..<sprite.height {
                for x in 0..<sprite.width {
                    guard let pixel = sprite.color(x: x, y: y) else { continue }
                    // Slight overlap hides hairline seams between neighbouring pixels.
                    let rect = CGRect(x: CGFloat(x) * p, y: CGFloat(y) * p, width: p + 0.5, height: p + 0.5)
                    context.fill(Path(rect), with: .color(Color(pixel)))
                }
            }
        }
        .frame(width: CGFloat(sprite.width) * p, height: CGFloat(sprite.height) * p)
    }
}

#Preview("Wally") {
    HStack(spacing: AIRPGTheme.Spacing.l) {
        PixelSpriteView(sprite: PixelArt.wally, pixelSize: 8)
        PixelSpriteView(sprite: PixelArt.wallyBlink, pixelSize: 8)
    }
    .padding()
    .background(AIRPGTheme.Palette.cream)
}
