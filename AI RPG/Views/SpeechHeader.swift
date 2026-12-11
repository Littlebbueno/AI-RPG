import SwiftUI

/// Pip on the left (feet on the grass line) with a paper speech bubble, over a sky band.
struct SpeechHeader: View {
    let face: PixelSprite
    let dialogue: String
    let pipIdentifier: String
    let dialogueIdentifier: String
    var compact = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .bottom, spacing: AIRPGTheme.Spacing.s) {
                PipIdleView(pixelSize: compact ? AIRPGTheme.PixelScale.sprite : AIRPGTheme.PixelScale.large,
                            face: face)
                    .accessibilityElement()
                    .accessibilityLabel("Pip, a tiny robot")
                    .accessibilityAddTraits(.isImage)
                    .accessibilityIdentifier(pipIdentifier)

                Text(dialogue)
                    .font(AIRPGTheme.Typography.body)
                    .foregroundStyle(AIRPGTheme.Colors.textPrimary)
                    .frame(maxWidth: .infinity, minHeight: compact ? 56 : 72, alignment: .topLeading)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier(dialogueIdentifier)
                    .id(dialogue)
                    .transition(.opacity)
                    .pixelPanel(padding: compact ? AIRPGTheme.Spacing.s : AIRPGTheme.Spacing.m)
                    .overlay(alignment: .topLeading) {
                        BubbleTail()
                            .offset(x: -AIRPGTheme.PixelScale.unit * 4 + AIRPGTheme.Shape.border, y: AIRPGTheme.Spacing.l)
                    }
                    .frame(maxHeight: .infinity, alignment: .top)
                    .animation(reduceMotion ? nil : .linear(duration: AIRPGTheme.Motion.tap), value: dialogue)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, AIRPGTheme.Spacing.screen)
            .padding(.top, AIRPGTheme.Spacing.s)
            .frame(maxWidth: AIRPGTheme.Layout.maxContentWidth)
            .frame(maxWidth: .infinity)
            .background(AIRPGTheme.Colors.skyMiddle.ignoresSafeArea(edges: .top))

            DitherRow(top: AIRPGTheme.Colors.skyMiddle, bottom: AIRPGTheme.Colors.grass)
            GroundStrip().frame(height: AIRPGTheme.PixelScale.unit * 3).clipped()
        }
    }
}
