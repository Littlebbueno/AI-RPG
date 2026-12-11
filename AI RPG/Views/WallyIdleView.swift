import SwiftUI

/// Wally idling: blinks every few seconds and bobs one art pixel. Still when Reduce Motion is on.
struct WallyIdleView: View {
    var pixelSize: CGFloat = AIRPGTheme.PixelScale.large
    /// Face shown when not blinking.
    var face: PixelSprite = PixelArt.wally

    static let blinkInterval: Double = 3
    static let blinkDuration: Double = 0.15

    /// The leg row of Wally's sprites (second-to-last row, above the feet).
    static func legRow(of sprite: PixelSprite) -> Int { max(sprite.height - 2, 0) }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var blinking = false
    @State private var bobUp = false

    var body: some View {
        let sprite = blinking && !reduceMotion ? PixelArt.wallyBlink : face
        // Bob = legs stretch one art pixel: the feet stay on the ground, the body rises.
        let shown = bobUp && !reduceMotion ? sprite.repeatingRow(Self.legRow(of: sprite)) : sprite
        PixelSpriteView(sprite: shown, pixelSize: pixelSize)
            .frame(height: CGFloat(sprite.height + 1) * pixelSize, alignment: .bottom)
            .task(id: reduceMotion) {
                blinking = false
                guard !reduceMotion else { return }
                while !Task.isCancelled {
                    try? await Task.sleep(for: .seconds(Self.blinkInterval))
                    guard !Task.isCancelled else { return }
                    blinking = true
                    try? await Task.sleep(for: .seconds(Self.blinkDuration))
                    blinking = false
                }
            }
            .task(id: reduceMotion) {
                bobUp = false
                guard !reduceMotion else { return }
                while !Task.isCancelled {
                    try? await Task.sleep(for: .seconds(AIRPGTheme.Motion.idleStep))
                    bobUp.toggle()
                }
            }
    }
}

#Preview {
    WallyIdleView()
}
