import SwiftUI

/// Pip idling: blinks every few seconds. Still when Reduce Motion is on.
struct PipIdleView: View {
    var pixelSize: CGFloat = AIRPGTheme.PixelScale.hero
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var blinking = false

    var body: some View {
        PixelSpriteView(sprite: blinking && !reduceMotion ? PixelArt.pipBlink : PixelArt.pip,
                        pixelSize: pixelSize)
            .task(id: reduceMotion) {
                blinking = false
                guard !reduceMotion else { return }
                while !Task.isCancelled {
                    try? await Task.sleep(for: .seconds(AIRPGTheme.Motion.blinkInterval))
                    guard !Task.isCancelled else { return }
                    blinking = true
                    try? await Task.sleep(for: .seconds(AIRPGTheme.Motion.blinkDuration))
                    blinking = false
                }
            }
    }
}

#Preview {
    PipIdleView()
}
