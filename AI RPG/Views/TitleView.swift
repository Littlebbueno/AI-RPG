import SwiftUI

/// First screen: game name, subtitle, Wally idling under a tiny glowing network, one Start button.
struct TitleView: View {
    let onStart: () -> Void
    @Environment(\.horizontalSizeClass) private var sizeClass

    /// Pixel scales for this size class (bigger art on iPad, still integer multiples).
    private struct Scales {
        let logo: CGFloat
        let hero: CGFloat
        let neuron: CGFloat
        let prop: CGFloat
        var network: CGSize { CGSize(width: neuron * 54, height: neuron * 32) }
    }

    private var scales: Scales {
        sizeClass == .regular
            ? Scales(logo: 12, hero: 16, neuron: 6, prop: AIRPGTheme.PixelScale.icon * 2)
            : Scales(logo: AIRPGTheme.PixelScale.logo, hero: AIRPGTheme.PixelScale.hero,
                     neuron: AIRPGTheme.Network.neuronScale, prop: AIRPGTheme.PixelScale.icon)
    }

    var body: some View {
        let scales = self.scales
        GeometryReader { proxy in
            let groundHeight = (max(proxy.size.height * 0.2, 176) / AIRPGTheme.PixelScale.unit).rounded() * AIRPGTheme.PixelScale.unit
            VStack(spacing: 0) {
                // Sky: colour bleeds under the status bar, content and stars stay inside the safe area.
                ZStack {
                    StarField(size: CGSize(width: proxy.size.width, height: proxy.size.height * 0.5))
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    skyColumn(scales)
                        .padding(.horizontal, AIRPGTheme.Spacing.screen)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(SkyBackdrop(duskFraction: 0.32, showStars: false).ignoresSafeArea(edges: .top))

                DitherRow(top: AIRPGTheme.Colors.skyMiddle, bottom: AIRPGTheme.Colors.background)

                stage(scales)
                    .padding(.top, AIRPGTheme.Spacing.l)
                    .padding(.horizontal, AIRPGTheme.Spacing.screen)
                    .frame(maxWidth: AIRPGTheme.Layout.maxContentWidth)
                    .frame(maxWidth: .infinity)
                    .background(AIRPGTheme.Colors.background)

                GroundStrip()
                    .ignoresSafeArea(edges: .bottom)
                    .overlay(alignment: .top) { startArea }
                    .frame(height: groundHeight)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("title.screen")
    }

    /// Logo, subtitle and network stacked with normal spacing, centred in the sky.
    private func skyColumn(_ scales: Scales) -> some View {
        VStack(spacing: AIRPGTheme.Spacing.m) {
            VStack(spacing: AIRPGTheme.Spacing.xs) {
                PixelText("Wally", color: AIRPGTheme.Palette.glow, shadow: AIRPGTheme.Palette.ink,
                          pixelSize: scales.logo)
                PixelText("Learns", color: AIRPGTheme.Palette.glowLight, shadow: AIRPGTheme.Palette.ink,
                          pixelSize: scales.logo)
            }
            .accessibilityRepresentation {
                Text("Wally Learns")
                    .accessibilityAddTraits(.isHeader)
            }
            .accessibilityIdentifier("title.name")

            Text("Teach a tiny robot brain")
                .font(AIRPGTheme.Typography.headline)
                .foregroundStyle(AIRPGTheme.Colors.textPrimary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("title.subtitle")

            MiniNetworkDecoration(neuronScale: scales.neuron)
                .frame(width: scales.network.width, height: scales.network.height)
                .padding(.top, AIRPGTheme.Spacing.xs)
        }
    }

    /// Wally and the props, bottom pixels resting on the grass line.
    private func stage(_ scales: Scales) -> some View {
        HStack(alignment: .bottom, spacing: 0) {
            ZStack(alignment: .bottom) {
                // Tomatoes sit inside the basket: drawn first so the basket rim covers their bottoms.
                HStack(spacing: -scales.prop * 4) {
                    PixelSpriteView(sprite: PixelArt.tomatoRed, pixelSize: scales.prop)
                    PixelSpriteView(sprite: PixelArt.tomatoRed, pixelSize: scales.prop)
                        .offset(y: scales.prop * 2)
                }
                .padding(.bottom, scales.prop * 4)
                PixelSpriteView(sprite: PixelArt.basket, pixelSize: scales.prop)
            }
            PixelSpriteView(sprite: PixelArt.sprout, pixelSize: scales.prop)
            Spacer(minLength: 0)
            WallyIdleView(pixelSize: scales.hero, face: PixelArt.wally)
                .accessibilityElement()
                .accessibilityLabel("Wally, a tiny robot")
                .accessibilityAddTraits(.isImage)
                .accessibilityIdentifier("title.wally")
            Spacer(minLength: 0)
            PixelSpriteView(sprite: PixelArt.sprout, pixelSize: scales.prop)
            VStack(spacing: 0) {
                PixelSpriteView(sprite: PixelArt.tomatoGreen, pixelSize: scales.prop)
                PixelSpriteView(sprite: PixelArt.crate, pixelSize: scales.prop)
            }
        }
    }

    private var startArea: some View {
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
    }
}

#Preview {
    TitleView(onStart: {})
}
