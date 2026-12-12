import SwiftUI

/// The opening story (spec 012): a scene on top (sunset, night, morning), the speaker's portrait,
/// name tab and speech bubble at the bottom, a Next arrow and a Skip button. Seven lines from
/// `Story.opening`, then Teach.
struct StoryView: View {
    let flow: GameFlow
    @State private var index = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var line: StoryLine { Story.opening[index] }

    var body: some View {
        GeometryReader { proxy in
            VStack(spacing: 0) {
                StorySceneView(scene: line.scene, index: index)
                    .overlay(alignment: .topTrailing) { skipButton }
                StoryDialogueBar(line: line, index: index,
                                 wallyScale: DialogueLayout.wallyScale(proxy.size),
                                 onNext: next)
            }
            .background(AIRPGTheme.Colors.background.ignoresSafeArea())
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("story.screen")
        .animation(reduceMotion ? nil : .easeInOut(duration: AIRPGTheme.Motion.standard), value: line.scene)
    }

    private func next() {
        if index < Story.opening.count - 1 {
            index += 1
        } else {
            flow.advance()
        }
    }

    private var skipButton: some View {
        Button {
            flow.markStorySeen()
            flow.advance()
        } label: {
            PixelText("Skip", pixelSize: AIRPGTheme.PixelScale.text)
                .padding(.horizontal, AIRPGTheme.Spacing.m)
                .padding(.vertical, 6)
                .frame(minWidth: AIRPGTheme.Layout.minTap, minHeight: AIRPGTheme.Layout.minTap - AIRPGTheme.Shape.depth)
                .pixelPanel(padding: 0)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Skip story")
        .accessibilityIdentifier("story.skip")
        .padding(.top, AIRPGTheme.Spacing.s)
        .padding(.trailing, AIRPGTheme.Spacing.screen)
    }
}

// MARK: - Which pictures each line uses (Design README, "Spec 012")

private enum StoryArt {
    /// Gohan's mood for each line of `Story.opening`.
    static func gohanScene(_ index: Int) -> PixelSprite {
        switch index {
        case 0: PixelArt.gohanTired
        case 1: PixelArt.gohanTalk
        case 3: PixelArt.gohanThinking
        case 6: PixelArt.gohanTalk
        default: PixelArt.gohanHappy
        }
    }

    static func gohanPortrait(_ index: Int) -> PixelSprite {
        switch index {
        case 0: PixelArt.gohanPortraitTired
        case 1: PixelArt.gohanPortraitTalk
        case 3: PixelArt.gohanPortraitThinking
        case 6: PixelArt.gohanPortraitTalk
        default: PixelArt.gohanPortraitHappy
        }
    }
}

// MARK: - Scene

/// The upper part of the story screen. Everything is composed from pixel sprites and rectangles on a
/// grid of `u` points per art pixel (4 on iPhone, 6 on iPad); characters are drawn at 2u with their feet
/// on the bottom edge.
private struct StorySceneView: View {
    let scene: StoryScene
    let index: Int

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let u: CGFloat = size.width >= 700 ? 6 : 4
            let groundHeight = min(68 * u, (size.height * 0.7 / u).rounded(.down) * u)
            let top = size.height - groundHeight
            ZStack(alignment: .topLeading) {
                sky(size: size, top: top, u: u)
                field(size: size, top: top, groundHeight: groundHeight, u: u)
                props(size: size, top: top, u: u)
            }
            .frame(width: size.width, height: size.height, alignment: .topLeading)
            .clipped()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(sceneLabel)
            .accessibilityValue(scene.rawValue)
            .accessibilityAddTraits(.isImage)
            .accessibilityIdentifier("story.scene")
        }
        .background { skyBackground.ignoresSafeArea(edges: .top) }
    }

    private var sceneLabel: String {
        switch scene {
        case .sunset: "Sunset in the tomato field"
        case .night: "Night: Gohan builds a robot"
        case .morning: "Morning in the tomato field"
        }
    }

    // MARK: Sky

    @ViewBuilder private var skyBackground: some View {
        switch scene {
        case .sunset, .morning:
            SkyBackdrop(duskFraction: 0.22, showStars: false)
        case .night:
            GeometryReader { proxy in
                VStack(spacing: 0) {
                    AIRPGTheme.Palette.night
                        .frame(height: (proxy.size.height * 0.22 / 4).rounded() * 4)
                    AIRPGTheme.Palette.dusk
                }
            }
        }
    }

    private func sky(size: CGSize, top: CGFloat, u: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            StarField(size: CGSize(width: size.width, height: size.height * 0.5))
            switch scene {
            case .sunset:
                PixelDisc(outer: 16, inner: 12, cell: u)
                    .offset(x: size.width * 0.78 - 16 * u, y: top - 13 * u - 16 * u)
                cloud(width: 18, cell: u).offset(x: size.width * 0.114, y: top - 191)
                cloud(width: 10, cell: u).offset(x: size.width * 0.42, y: top - 122)
            case .night:
                PixelMoon(cell: u)
                    .offset(x: size.width * 0.675, y: top - 218)
            case .morning:
                PixelDisc(outer: 16, inner: 12, cell: u)
                    .offset(x: size.width * 0.29 - 16 * u, y: top - 21 * u - 16 * u)
                cloud(width: 18, cell: u).offset(x: size.width * 0.114, y: top - 191)
                cloud(width: 10, cell: u).offset(x: size.width * 0.42, y: top - 122)
            }
        }
    }

    private func cloud(width: Int, cell: CGFloat) -> some View {
        VStack(spacing: 0) {
            AIRPGTheme.Palette.cream.frame(width: CGFloat(width - 6) * cell, height: 2 * cell)
                .frame(width: CGFloat(width) * cell, alignment: .center)
            AIRPGTheme.Palette.cream.frame(width: CGFloat(width) * cell, height: 3 * cell)
        }
    }

    // MARK: Field: fence, grass line, two rows of staked plants

    private func field(size: CGSize, top: CGFloat, groundHeight: CGFloat, u: CGFloat) -> some View {
        let tile = 16 * u
        let tiles = Int((size.width / tile).rounded(.up)) + 1
        return ZStack(alignment: .topLeading) {
            AIRPGTheme.Colors.ground
                .frame(width: size.width, height: groundHeight)
                .offset(y: top)
            // Rows of plants, back row first; each row stands on a strip of soil.
            plantRow(y: top + 2 * u, soilY: top + 24 * u, green: false, start: -2, tiles: tiles, size: size, u: u)
            plantRow(y: top + 24 * u, soilY: top + 46 * u, green: true, start: 8, tiles: tiles, size: size, u: u)
            // Fence on the horizon, then the grass line.
            HStack(spacing: 0) {
                ForEach(0..<tiles, id: \.self) { _ in PixelSpriteView(sprite: PixelArt.fence, pixelSize: u) }
            }
            .offset(y: top - 9 * u)
            AIRPGTheme.Colors.grass
                .frame(width: size.width, height: 2 * u)
                .offset(y: top)
            AIRPGTheme.Palette.leafDark
                .frame(width: size.width, height: 2 * u)
                .offset(y: size.height - 2 * u)
        }
    }

    private func plantRow(y: CGFloat, soilY: CGFloat, green: Bool, start: Int, tiles: Int,
                          size: CGSize, u: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            HStack(spacing: 0) {
                ForEach(0..<tiles, id: \.self) { _ in PixelSpriteView(sprite: PixelArt.soil, pixelSize: u) }
            }
            .offset(y: soilY)
            ForEach(0..<(Int(size.width / (22 * u)) + 2), id: \.self) { i in
                PixelSpriteView(sprite: green ? PixelArt.tomatoPlantGreen : PixelArt.tomatoPlant, pixelSize: u)
                    .offset(x: CGFloat(start + 22 * i) * u, y: y)
            }
        }
    }

    // MARK: Characters and props

    private func props(size: CGSize, top: CGFloat, u: CGFloat) -> some View {
        let s = 2 * u
        let bottom = size.height
        return ZStack(alignment: .topLeading) {
            switch scene {
            case .sunset:
                // The basket of picked tomatoes on the left; Gohan stands on the right.
                basket(u: u).offset(x: size.width * 0.14, y: bottom - 7 * u - 9 * u)
                gohan(scale: s, x: size.width * 0.5, bottom: bottom)
            case .night:
                gohan(scale: s, x: size.width * 0.06, bottom: bottom)
                let crateX = size.width * 0.55
                let crateTop = bottom - 2 * u - 11 * s
                PixelSpriteView(sprite: PixelArt.crate, pixelSize: s)
                    .offset(x: crateX, y: crateTop)
                if index == 2 {
                    // The idea: a spare neuron and a wrench on the empty workbench.
                    PixelSpriteView(sprite: PixelArt.neuronOff, pixelSize: u)
                        .offset(x: crateX + 3 * s, y: crateTop - 8 * u)
                    PixelSpriteView(sprite: PixelArt.wrench, pixelSize: u)
                        .offset(x: crateX + 9 * s, y: crateTop - 9 * u)
                } else {
                    PixelSpriteView(sprite: PixelArt.wallySleeping, pixelSize: s)
                        .offset(x: crateX - s, y: crateTop - 21 * s + 2 * u)
                    PixelSpriteView(sprite: PixelArt.wrench, pixelSize: u)
                        .offset(x: crateX - 10 * u, y: bottom - 16 * u)
                }
            case .morning:
                gohan(scale: s, x: size.width * 0.06, bottom: bottom)
                WallyIdleView(pixelSize: s, face: PixelArt.wally)
                    .offset(x: size.width * 0.59, y: bottom - CGFloat(PixelArt.wally.height + 1) * s)
                ForEach(Array(sparkles(top: top).enumerated()), id: \.offset) { _, point in
                    PixelSpriteView(sprite: PixelArt.star, pixelSize: u)
                        .offset(x: size.width * point.x, y: point.y)
                }
            }
        }
    }

    private func sparkles(top: CGFloat) -> [CGPoint] {
        [CGPoint(x: 0.63, y: top + 48), CGPoint(x: 0.9, y: top + 32), CGPoint(x: 0.95, y: top + 94)]
    }

    private func gohan(scale: CGFloat, x: CGFloat, bottom: CGFloat) -> some View {
        PixelSpriteView(sprite: StoryArt.gohanScene(index), pixelSize: scale)
            .offset(x: x, y: bottom - CGFloat(PixelArt.gohan.height) * scale)
    }

    private func basket(u: CGFloat) -> some View {
        ZStack(alignment: .bottomLeading) {
            HStack(spacing: 0) {
                ForEach(["tomatoRed", "tomatoRed", "tomatoGreen"], id: \.self) { name in
                    PixelSpriteView(sprite: name == "tomatoGreen" ? PixelArt.tomatoGreen : PixelArt.tomatoRed,
                                    pixelSize: u * 0.75)
                }
            }
            .padding(.bottom, 6 * u)
            .padding(.leading, u)
            PixelSpriteView(sprite: PixelArt.basket, pixelSize: u)
        }
    }
}

/// A flat pixel disc: a pale halo ring around a glowing core (the sun). `cell` points per art pixel.
private struct PixelDisc: View {
    let outer: Int
    let inner: Int
    let cell: CGFloat

    var body: some View {
        Canvas(rendersAsynchronously: false) { context, _ in
            for y in -outer...outer {
                for x in -outer...outer {
                    let d = x * x + y * y
                    let color: Color
                    if d <= inner * inner + inner { color = AIRPGTheme.Palette.glow }
                    else if d <= outer * outer + outer { color = AIRPGTheme.Palette.glowLight }
                    else { continue }
                    context.fill(Path(CGRect(x: CGFloat(x + outer) * cell, y: CGFloat(y + outer) * cell,
                                             width: cell, height: cell)), with: .color(color))
                }
            }
        }
        .frame(width: CGFloat(outer * 2 + 1) * cell, height: CGFloat(outer * 2 + 1) * cell)
    }
}

/// A crescent moon: a pale disc with a bite taken out of its upper right.
private struct PixelMoon: View {
    let cell: CGFloat

    var body: some View {
        Canvas(rendersAsynchronously: false) { context, _ in
            let r = 9
            for y in -r...r {
                for x in -r...r {
                    guard x * x + y * y <= r * r + r else { continue }
                    let dx = x - 4, dy = y + 3
                    guard dx * dx + dy * dy > 8 * 8 + 8 else { continue }
                    context.fill(Path(CGRect(x: CGFloat(x + r) * cell, y: CGFloat(y + r) * cell,
                                             width: cell, height: cell)),
                                 with: .color(AIRPGTheme.Palette.glowLight))
                }
            }
        }
        .frame(width: 19 * cell, height: 19 * cell)
    }
}

// MARK: - Dialogue bar

/// Spec 006's dialogue bar with a speaker: portrait on the left, bubble with a name tab on the right.
private struct StoryDialogueBar: View {
    let line: StoryLine
    let index: Int
    let wallyScale: CGFloat
    let onNext: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Gohan's portrait is 18 px wide against Wally's 16: scaled down a little to keep the same slot.
    private var portraitScale: CGFloat { (wallyScale * 7 / 8).rounded(.down) }
    /// The bar has one height for every line: the picture slot is always as tall as Wally's.
    private var slotHeight: CGFloat { CGFloat(PixelArt.wally.height + 1) * wallyScale }
    /// Clear space between the scene characters' feet and the top of the portrait.
    private let portraitGap = AIRPGTheme.Spacing.xs

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .bottom, spacing: AIRPGTheme.Spacing.m) {
                portrait
                bubble
                    .padding(.bottom, AIRPGTheme.Spacing.xs)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, portraitGap)
            .padding(.leading, AIRPGTheme.Spacing.s)
            .padding(.trailing, AIRPGTheme.Spacing.l)
            .frame(maxWidth: DialogueLayout.maxBarWidth)
            .frame(maxWidth: .infinity)

            GroundStrip()
                .frame(height: AIRPGTheme.PixelScale.unit * 3)
                .clipped()
                .background(alignment: .top) {
                    GroundStrip().ignoresSafeArea(edges: .bottom)
                }
        }
    }

    @ViewBuilder private var portrait: some View {
        Group {
            if line.speaker == .wally {
                WallyIdleView(pixelSize: wallyScale, face: PixelArt.wally)
            } else {
                PixelSpriteView(sprite: StoryArt.gohanPortrait(index), pixelSize: portraitScale)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(line.speaker == .wally ? "Wally, a tiny robot" : "Gohan, an old farmer")
        .accessibilityAddTraits(.isImage)
        .accessibilityIdentifier("story.portrait")
    }

    private var bubble: some View {
        VStack(alignment: .leading, spacing: AIRPGTheme.Spacing.xs) {
            // Every line is laid out invisibly, so the bubble keeps the height of the longest one.
            ZStack(alignment: .topLeading) {
                ForEach(Story.opening.indices, id: \.self) { other in
                    lineText(Story.opening[other].text)
                        .hidden()
                        .accessibilityHidden(true)
                }
                lineText(line.text)
                    .accessibilityIdentifier("story.dialogue")
                    .id(index)
                    .transition(.opacity)
            }
            HStack {
                Spacer(minLength: 0)
                DialogueNextButton(identifier: "story.next", action: onNext)
            }
        }
        .padding(.top, AIRPGTheme.Spacing.s)
        .frame(minHeight: slotHeight - AIRPGTheme.Spacing.xs - AIRPGTheme.Spacing.m * 2 - AIRPGTheme.Shape.depth)
        .pixelPanel(padding: AIRPGTheme.Spacing.m)
        .overlay(alignment: .topLeading) {
            BubbleTail()
                .offset(x: -AIRPGTheme.PixelScale.unit * 4 + AIRPGTheme.Shape.border,
                        y: min(AIRPGTheme.Spacing.xxl + AIRPGTheme.Spacing.m, slotHeight * 0.38))
        }
        .overlay(alignment: .topLeading) {
            nameTab
                .offset(x: AIRPGTheme.Spacing.s, y: -22)
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: onNext)
        .animation(reduceMotion ? nil : .linear(duration: AIRPGTheme.Motion.tap), value: index)
    }

    private func lineText(_ text: String) -> some View {
        Text(text)
            .font(AIRPGTheme.Typography.body)
            .foregroundStyle(AIRPGTheme.Colors.textPrimary)
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var nameTab: some View {
        let isGohan = line.speaker == .gohan
        let fill = isGohan ? AIRPGTheme.Palette.indigo : AIRPGTheme.Colors.primary
        return PixelText(line.speaker.displayName,
                         color: isGohan ? AIRPGTheme.Palette.cream : AIRPGTheme.Palette.ink,
                         pixelSize: 3)
            .padding(.horizontal, AIRPGTheme.Spacing.s)
            .padding(.vertical, AIRPGTheme.Spacing.xs)
            .background(PixelPanelBackground(fill: fill, shade: fill))
            .accessibilityRepresentation { Text(line.speaker.displayName) }
            .accessibilityIdentifier("story.speaker")
    }
}

#Preview {
    StoryView(flow: GameFlow(stage: .story))
}
