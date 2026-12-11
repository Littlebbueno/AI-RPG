import SwiftUI

/// Pip idling: blinks every few seconds and bobs one art pixel. Still when Reduce Motion is on.
struct PipIdleView: View {
    var pixelSize: CGFloat = AIRPGTheme.PixelScale.large
    /// Face shown when not blinking.
    var face: PixelSprite = PixelArt.pip

    static let blinkInterval: Double = 3
    static let blinkDuration: Double = 0.15

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var blinking = false
    @State private var bobUp = false

    var body: some View {
        PixelSpriteView(sprite: blinking && !reduceMotion ? PixelArt.pipBlink : face, pixelSize: pixelSize)
            .offset(y: bobUp && !reduceMotion ? -pixelSize : 0)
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
    PipIdleView()
}
