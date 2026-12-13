import SwiftUI

/// First screen: game name, subtitle, Pip idling under a tiny glowing network, one Start button.
struct TitleView: View {
    let onStart: () -> Void
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dynamicTypeSize) private var typeSize
    private var large: Bool { typeSize.isAccessibilitySize }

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
            if large {
                largeBody(proxy, scales)
            } else {
                defaultBody(proxy, scales)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("title.screen")
    }

    /// Spec 016: at the accessibility text sizes the whole title scrolls, nothing is clipped.
    private func largeBody(_ proxy: GeometryProxy, _ scales: Scales) -> some View {
        let margin = AIRPGTheme.Layout.accessibilityMargin
        let width = min(proxy.size.width, AIRPGTheme.Layout.maxContentWidth) - margin * 2
        // Largest whole-pixel logo that fits the width ("LEARNS" plus its shadow).
        let units = CGFloat(PixelFont.width(of: "LEARNS"))
        let logo = max(4, ((width - 8) / units).rounded(.down))
        var big = scales
        big = Scales(logo: logo, hero: sizeClass == .regular ? scales.hero : AIRPGTheme.LargeText.titleHeroScale,
                     neuron: scales.neuron, prop: scales.prop)
        return ScrollView {
            VStack(spacing: 0) {
                VStack(spacing: AIRPGTheme.Spacing.m) {
                    skyColumn(big, fitting: true)
                }
                .padding(.horizontal, margin)
                .padding(.top, proxy.safeAreaInsets.top + AIRPGTheme.Spacing.m)
                .padding(.bottom, AIRPGTheme.Spacing.l)
                .frame(maxWidth: .infinity)
                .background(SkyBackdrop(duskFraction: 0.32, showStars: false).ignoresSafeArea(edges: .top))

                DitherRow(top: AIRPGTheme.Colors.skyMiddle, bottom: AIRPGTheme.Colors.background)

                stage(big)
                    .padding(.top, AIRPGTheme.Spacing.l)
                    .padding(.horizontal, margin)
                    .frame(maxWidth: AIRPGTheme.Layout.maxContentWidth)
                    .frame(maxWidth: .infinity)
                    .background(AIRPGTheme.Colors.background)

                VStack(spacing: 0) {
                    GroundStrip().frame(height: 12)
                    startArea
                        .padding(.horizontal, margin)
                        .padding(.bottom, AIRPGTheme.Spacing.xl + proxy.safeAreaInsets.bottom)
                        .frame(maxWidth: .infinity)
                        .background(AIRPGTheme.Colors.ground)
                }
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(AIRPGTheme.Colors.ground.ignoresSafeArea())
        .ignoresSafeArea(edges: [.top, .bottom])
    }

    @ViewBuilder
    private func defaultBody(_ proxy: GeometryProxy, _ original: Scales) -> some View {
        // Short phones (iPhone SE, spec 016 AC11): smaller logo, Pip and network so Start stays on screen.
        let short = proxy.size.height < AIRPGTheme.ShortPhone.maxHeight && sizeClass != .regular
        let scales = short
            ? Scales(logo: AIRPGTheme.ShortPhone.titleLogoScale, hero: AIRPGTheme.ShortPhone.titleHeroScale,
                     neuron: AIRPGTheme.ShortPhone.titleNeuronScale, prop: original.prop)
            : original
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

    /// Logo, subtitle and network stacked with normal spacing, centred in the sky.
    private func skyColumn(_ scales: Scales, fitting: Bool = false) -> some View {
        VStack(spacing: AIRPGTheme.Spacing.m) {
            VStack(spacing: AIRPGTheme.Spacing.xs) {
                PixelText("Pip", color: AIRPGTheme.Palette.glow, shadow: AIRPGTheme.Palette.ink,
                          pixelSize: scales.logo, scalesWithType: !fitting)
                PixelText("Learns", color: AIRPGTheme.Palette.glowLight, shadow: AIRPGTheme.Palette.ink,
                          pixelSize: scales.logo, scalesWithType: !fitting)
            }
            .accessibilityRepresentation {
                Text("Pip Learns")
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

    /// Pip and the props, bottom pixels resting on the grass line.
    private func stage(_ scales: Scales) -> some View {
        HStack(alignment: .bottom, spacing: 0) {
            ZStack(alignment: .bottom) {
                // Apples sit inside the basket: drawn first so the basket rim covers their bottoms.
                HStack(spacing: -scales.prop * 4) {
                    PixelSpriteView(sprite: PixelArt.appleRed, pixelSize: scales.prop)
                    PixelSpriteView(sprite: PixelArt.appleRed, pixelSize: scales.prop)
                        .offset(y: scales.prop * 2)
                }
                .padding(.bottom, scales.prop * 4)
                PixelSpriteView(sprite: PixelArt.basket, pixelSize: scales.prop)
            }
            PixelSpriteView(sprite: PixelArt.sprout, pixelSize: scales.prop)
            Spacer(minLength: 0)
            PipIdleView(pixelSize: scales.hero, face: PixelArt.pip)
                .accessibilityElement()
                .accessibilityLabel("Pip, a tiny robot")
                .accessibilityAddTraits(.isImage)
                .accessibilityIdentifier("title.pip")
            Spacer(minLength: 0)
            PixelSpriteView(sprite: PixelArt.sprout, pixelSize: scales.prop)
            VStack(spacing: 0) {
                PixelSpriteView(sprite: PixelArt.appleGreen, pixelSize: scales.prop)
                PixelSpriteView(sprite: PixelArt.crate, pixelSize: scales.prop)
            }
        }
    }

    private var startArea: some View {
        VStack(spacing: AIRPGTheme.Spacing.s) {
            Button(action: onStart) {
                PixelText("Start", pixelSize: AIRPGTheme.PixelScale.button)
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
