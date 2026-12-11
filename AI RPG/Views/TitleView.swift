import SwiftUI

/// First screen: game name, subtitle, Pip idling and one Start button.
struct TitleView: View {
    let onStart: () -> Void
    @Environment(\.horizontalSizeClass) private var sizeClass

    private var isRegular: Bool { sizeClass == .regular }
    private var logoPixel: CGFloat { isRegular ? AIRPGTheme.PixelScale.logo * 1.75 : AIRPGTheme.PixelScale.logo }
    private var pipPixel: CGFloat { isRegular ? AIRPGTheme.PixelScale.hero * 1.5 : AIRPGTheme.PixelScale.hero }

    var body: some View {
        ZStack {
            LinearGradient(colors: [AIRPGTheme.Palette.dusk, AIRPGTheme.Palette.lavender, AIRPGTheme.Palette.cream],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack(spacing: AIRPGTheme.Spacing.l) {
                Spacer(minLength: AIRPGTheme.Spacing.m)

                VStack(spacing: AIRPGTheme.Spacing.s) {
                    PixelText("Pip", color: AIRPGTheme.Palette.glow, shadow: AIRPGTheme.Palette.ink,
                              pixelSize: logoPixel)
                    PixelText("Learns", color: AIRPGTheme.Palette.glow, shadow: AIRPGTheme.Palette.ink,
                              pixelSize: logoPixel)
                }
                .accessibilityRepresentation {
                    Text("Pip Learns")
                        .accessibilityAddTraits(.isHeader)
                }
                .accessibilityIdentifier("title.name")

                Text("Teach a tiny robot brain")
                    .font(AIRPGTheme.Typography.subtitle)
                    .foregroundStyle(AIRPGTheme.Palette.ink)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, AIRPGTheme.Spacing.l)
                    .accessibilityIdentifier("title.subtitle")

                Spacer(minLength: AIRPGTheme.Spacing.m)

                VStack(spacing: 0) {
                    PipIdleView(pixelSize: pipPixel)
                        .accessibilityElement()
                        .accessibilityLabel("Pip, a tiny robot")
                        .accessibilityAddTraits(.isImage)
                        .accessibilityIdentifier("title.pip")
                    Capsule()
                        .fill(AIRPGTheme.Palette.sand)
                        .frame(width: pipPixel * 14, height: pipPixel * 2)
                        .accessibilityHidden(true)
                }

                Spacer(minLength: AIRPGTheme.Spacing.m)

                Button(action: onStart) {
                    Text("Start")
                }
                .buttonStyle(PixelButtonStyle())
                .accessibilityIdentifier("title.start")

                Spacer(minLength: AIRPGTheme.Spacing.l)
            }
            .padding(AIRPGTheme.Spacing.m)
            .frame(maxWidth: 600)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("title.screen")
    }
}

/// Chunky pixel-style primary button: teal body, ink outline, drop shadow that sinks when pressed.
struct PixelButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        configuration.label
            .font(AIRPGTheme.Typography.button)
            .foregroundStyle(AIRPGTheme.Palette.ink)
            .padding(.horizontal, AIRPGTheme.Spacing.xl)
            .padding(.vertical, AIRPGTheme.Spacing.m)
            .frame(minWidth: 180, minHeight: 44)
            .background(pressed ? AIRPGTheme.Palette.tealDark : AIRPGTheme.Palette.teal,
                        in: RoundedRectangle(cornerRadius: AIRPGTheme.Radius.button))
            .overlay(RoundedRectangle(cornerRadius: AIRPGTheme.Radius.button)
                .strokeBorder(AIRPGTheme.Palette.ink, lineWidth: 3))
            .background(RoundedRectangle(cornerRadius: AIRPGTheme.Radius.button)
                .fill(AIRPGTheme.Palette.ink)
                .offset(y: pressed ? 0 : 4))
            .offset(y: pressed ? 4 : 0)
    }
}

#Preview {
    TitleView(onStart: {})
}
