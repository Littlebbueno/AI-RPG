import SwiftUI

/// First screen: game name, subtitle, Pip idling under a tiny glowing network, one Start button.
struct TitleView: View {
    let onStart: () -> Void

    var body: some View {
        GeometryReader { proxy in
            let groundHeight = max(proxy.size.height * 0.24, 200)
            ZStack(alignment: .bottom) {
                VStack(spacing: 0) {
                    SkyBackdrop(duskFraction: 0.22)
                    DitherRow(top: AIRPGTheme.Colors.skyMiddle, bottom: AIRPGTheme.Colors.background)
                    AIRPGTheme.Colors.background.frame(height: proxy.size.height * 0.22)
                    GroundStrip().frame(height: groundHeight)
                }
                .ignoresSafeArea()

                VStack(spacing: 0) {
                    logo
                        .padding(.top, AIRPGTheme.Spacing.l)

                    Text("Teach a tiny robot brain")
                        .font(AIRPGTheme.Typography.headline)
                        .foregroundStyle(AIRPGTheme.Colors.textPrimary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, AIRPGTheme.Spacing.m)
                        .accessibilityIdentifier("title.subtitle")

                    MiniNetworkDecoration()
                        .frame(width: 216, height: 128)
                        .padding(.vertical, AIRPGTheme.Spacing.m)
                        .frame(maxHeight: .infinity)

                    stage

                    VStack(spacing: AIRPGTheme.Spacing.s) {
                        Button(action: onStart) {
                            PixelText("Start", pixelSize: AIRPGTheme.PixelScale.text)
                        }
                        .buttonStyle(PixelButtonStyle())
                        .frame(width: 216)
                        .accessibilityLabel("Start")
                        .accessibilityIdentifier("title.start")

                        Text("About 3 minutes · works offline")
                            .font(AIRPGTheme.Typography.callout)
                            .foregroundStyle(AIRPGTheme.Colors.textPrimary)
                    }
                    .padding(.top, AIRPGTheme.Spacing.xl)
                    .padding(.bottom, AIRPGTheme.Spacing.l)
                    .frame(height: groundHeight - AIRPGTheme.PixelScale.unit * 3, alignment: .top)
                }
                .padding(.horizontal, AIRPGTheme.Spacing.screen)
                .frame(maxWidth: AIRPGTheme.Layout.maxContentWidth)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("title.screen")
    }

    private var logo: some View {
        VStack(spacing: AIRPGTheme.Spacing.xs) {
            PixelText("Pip", color: AIRPGTheme.Palette.glow, shadow: AIRPGTheme.Palette.ink,
                      pixelSize: AIRPGTheme.PixelScale.logo)
            PixelText("Learns", color: AIRPGTheme.Palette.glowLight, shadow: AIRPGTheme.Palette.ink,
                      pixelSize: AIRPGTheme.PixelScale.logo)
        }
        .accessibilityRepresentation {
            Text("Pip Learns")
                .accessibilityAddTraits(.isHeader)
        }
        .accessibilityIdentifier("title.name")
    }

    /// Pip on the grass line between a basket of ripe apples and a crate with a green one.
    private var stage: some View {
        HStack(alignment: .bottom, spacing: 0) {
            ZStack(alignment: .bottom) {
                PixelSpriteView(sprite: PixelArt.basket, pixelSize: AIRPGTheme.PixelScale.icon)
                HStack(spacing: -AIRPGTheme.PixelScale.unit * 3) {
                    PixelSpriteView(sprite: PixelArt.appleRed, pixelSize: AIRPGTheme.PixelScale.icon)
                    PixelSpriteView(sprite: PixelArt.appleRed, pixelSize: AIRPGTheme.PixelScale.icon)
                        .offset(y: AIRPGTheme.PixelScale.unit * 2)
                }
                .offset(y: -AIRPGTheme.PixelScale.icon * 6)
            }
            PixelSpriteView(sprite: PixelArt.sprout, pixelSize: AIRPGTheme.PixelScale.icon)
            Spacer(minLength: 0)
            PipIdleView(pixelSize: AIRPGTheme.PixelScale.hero, face: PixelArt.pipHappy)
                .accessibilityElement()
                .accessibilityLabel("Pip, a tiny robot")
                .accessibilityAddTraits(.isImage)
                .accessibilityIdentifier("title.pip")
            Spacer(minLength: 0)
            PixelSpriteView(sprite: PixelArt.sprout, pixelSize: AIRPGTheme.PixelScale.icon)
            VStack(spacing: 0) {
                PixelSpriteView(sprite: PixelArt.appleGreen, pixelSize: AIRPGTheme.PixelScale.icon)
                PixelSpriteView(sprite: PixelArt.crate, pixelSize: AIRPGTheme.PixelScale.icon)
            }
        }
        .accessibilityElement(children: .contain)
    }
}

#Preview {
    TitleView(onStart: {})
}
