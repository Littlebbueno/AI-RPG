import SwiftUI

/// The RPG-style dialogue bar at the bottom of every dialogue scene (spec 006, design README §10,
/// spec 013): the speaker (Gohan or Wally) standing on the grass on the left, the paper speech
/// bubble on the right with its tail pointing at the speaker's face and a name plate on the
/// portrait (design README, spec 013). The scene's buttons sit 24 pt above it, so nothing pokes
/// out above the bubble. Grass and sand fill the home-indicator area.
/// The bubble is at least Wally's height and grows upward with Dynamic Type.
struct DialogueBar<Accessory: View>: View {
    let speaker: Speaker
    /// Wally's face (idle, happy…) when Wally speaks.
    let face: PixelSprite
    /// Gohan's portrait when Gohan speaks (`PixelArt.gohanPortrait*`).
    var gohanFace: PixelSprite = PixelArt.gohanPortraitTalk
    let dialogue: String
    /// Identifier of Wally's portrait (`<scene>.wally`); only exists while Wally speaks.
    let wallyIdentifier: String
    /// Identifier of Gohan's portrait (`<scene>.gohan`); only exists while Gohan speaks.
    let gohanIdentifier: String
    /// Identifier of the name plate (`<scene>.speaker`).
    let speakerIdentifier: String
    let dialogueIdentifier: String
    /// Wally's pixel scale: 8 on iPhone, 12 on iPad, smaller on short windows (`DialogueLayout.wallyScale`).
    var wallyScale: CGFloat = AIRPGTheme.PixelScale.large
    /// Called when the bubble is tapped (Teach uses it to advance the intro).
    var onTap: (() -> Void)?
    /// Shown at the bubble's bottom-right, next to the text (Teach's "next" arrow).
    @ViewBuilder var accessory: () -> Accessory

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var wallyHeight: CGFloat { CGFloat(PixelArt.wally.height + 1) * wallyScale }
    /// Gohan's portrait is 18 px wide against Wally's 16: scaled down a little to keep the same slot.
    private var gohanScale: CGFloat { (wallyScale * 7 / 8).rounded(.down) }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .bottom, spacing: AIRPGTheme.Spacing.m) {
                portrait

                bubble
                    .padding(.bottom, AIRPGTheme.Spacing.xs)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.leading, AIRPGTheme.Spacing.s)
            .padding(.trailing, AIRPGTheme.Spacing.l)
            .frame(maxWidth: DialogueLayout.maxBarWidth)
            .frame(maxWidth: .infinity)

            // Grass starts right under Wally's feet; the sand fills from the grass to the screen edge
            // (the home-indicator area), so the background runs through the bottom safe area.
            GroundStrip()
                .frame(height: AIRPGTheme.PixelScale.unit * 3)
                .clipped()
                .background(alignment: .top) {
                    GroundStrip().ignoresSafeArea(edges: .bottom)
                }
        }
    }

    private var portrait: some View {
        portraitImage
            .overlay(alignment: .bottom) {
                SpeakerNamePlate(speaker: speaker, identifier: speakerIdentifier)
                    .padding(.bottom, SpeakerNamePlate.groundGap)
            }
    }

    @ViewBuilder private var portraitImage: some View {
        switch speaker {
        case .wally:
            WallyIdleView(pixelSize: wallyScale, face: face)
                .accessibilityElement()
                .accessibilityLabel(speaker.portraitLabel)
                .accessibilityAddTraits(.isImage)
                .accessibilityIdentifier(wallyIdentifier)
        case .gohan:
            PixelSpriteView(sprite: gohanFace, pixelSize: gohanScale)
                .accessibilityElement()
                .accessibilityLabel(speaker.portraitLabel)
                .accessibilityAddTraits(.isImage)
                .accessibilityIdentifier(gohanIdentifier)
        }
    }

    private var bubble: some View {
        HStack(alignment: .bottom, spacing: AIRPGTheme.Spacing.xs) {
            Text(dialogue)
                .font(AIRPGTheme.Typography.body)
                .foregroundStyle(AIRPGTheme.Colors.textPrimary)
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier(dialogueIdentifier)
                .id(dialogue)
                .transition(.opacity)
                .frame(maxHeight: .infinity, alignment: .top)

            accessory()
        }
        .frame(minHeight: wallyHeight - AIRPGTheme.Spacing.xs - AIRPGTheme.Spacing.m * 2 - AIRPGTheme.Shape.depth)
        .pixelPanel(padding: AIRPGTheme.Spacing.m)
        .overlay(alignment: .topLeading) {
            BubbleTail()
                .offset(x: -AIRPGTheme.PixelScale.unit * 4 + AIRPGTheme.Shape.border,
                        y: min(AIRPGTheme.Spacing.xxl + AIRPGTheme.Spacing.m, wallyHeight * 0.38))
        }
        .contentShape(Rectangle())
        .onTapGesture { onTap?() }
        .animation(reduceMotion ? nil : .linear(duration: AIRPGTheme.Motion.tap), value: dialogue)
    }
}

extension DialogueBar where Accessory == EmptyView {
    init(speaker: Speaker, face: PixelSprite, gohanFace: PixelSprite = PixelArt.gohanPortraitTalk,
         dialogue: String, wallyIdentifier: String, gohanIdentifier: String, speakerIdentifier: String,
         dialogueIdentifier: String, wallyScale: CGFloat = AIRPGTheme.PixelScale.large) {
        self.init(speaker: speaker, face: face, gohanFace: gohanFace, dialogue: dialogue,
                  wallyIdentifier: wallyIdentifier, gohanIdentifier: gohanIdentifier,
                  speakerIdentifier: speakerIdentifier, dialogueIdentifier: dialogueIdentifier,
                  wallyScale: wallyScale, onTap: nil) { EmptyView() }
    }
}

/// The speaker's name on the portrait, centred, 4 pt above the grass (design README, spec 013):
/// GOHAN on indigo with cream text, WALLY on teal with ink text. Pixel text, so Dynamic Type
/// never touches it and it can never clip the bubble text.
struct SpeakerNamePlate: View {
    let speaker: Speaker
    let identifier: String

    static let height: CGFloat = 44
    static let groundGap: CGFloat = 4

    var body: some View {
        let isGohan = speaker == .gohan
        let fill = isGohan ? AIRPGTheme.Palette.indigo : AIRPGTheme.Colors.primary
        PixelText(speaker.displayName,
                  color: isGohan ? AIRPGTheme.Palette.cream : AIRPGTheme.Palette.ink,
                  pixelSize: 4)
            .padding(.horizontal, AIRPGTheme.Spacing.s)
            .frame(height: Self.height)
            .background(PixelPanelBackground(fill: fill, shade: fill))
            .fixedSize()
            .accessibilityRepresentation { Text(speaker.displayName) }
            .accessibilityIdentifier(identifier)
    }
}

/// The speaker's name on the bubble's top-left edge (the 012 story only): GOHAN on indigo with cream text, WALLY on teal with ink text.
struct SpeakerNameTab: View {
    let speaker: Speaker
    let identifier: String

    /// How far the tab rises above the bubble's top edge.
    static let overhang: CGFloat = 12

    var body: some View {
        let isGohan = speaker == .gohan
        let fill = isGohan ? AIRPGTheme.Palette.indigo : AIRPGTheme.Colors.primary
        PixelText(speaker.displayName,
                  color: isGohan ? AIRPGTheme.Palette.cream : AIRPGTheme.Palette.ink,
                  pixelSize: 3)
            .padding(.horizontal, AIRPGTheme.Spacing.s)
            .padding(.vertical, AIRPGTheme.Spacing.xs)
            .background(PixelPanelBackground(fill: fill, shade: fill))
            .accessibilityRepresentation { Text(speaker.displayName) }
            .accessibilityIdentifier(identifier)
    }
}

enum DialogueLayout {
    /// The bar is centred and capped on iPad.
    static let maxBarWidth: CGFloat = 640
    /// Gap between the button row and the bar.
    static let buttonGap: CGFloat = AIRPGTheme.Spacing.l

    /// 12 pt on iPad, 8 pt on iPhone, 6 pt on short windows (where everything must still fit).
    static func wallyScale(_ size: CGSize) -> CGFloat {
        if size.width >= 700 && size.height >= 900 { return AIRPGTheme.PixelScale.hero }
        if size.height < 760 { return 6 }
        return AIRPGTheme.PixelScale.large
    }
}

/// Teal "next" arrow inside a speech bubble (Teach intro, Train help).
struct DialogueNextButton: View {
    let identifier: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            NextArrow()
                .frame(width: AIRPGTheme.Layout.minTap, height: AIRPGTheme.Layout.minTap)
                .background(PixelPanelBackground(fill: AIRPGTheme.Colors.primary,
                                                 shade: AIRPGTheme.Colors.primaryShade))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Next")
        .accessibilityIdentifier(identifier)
    }
}

/// Pixel "play" arrow for the dialogue Next button.
struct NextArrow: View {
    var body: some View {
        Canvas(rendersAsynchronously: false) { context, size in
            let u = AIRPGTheme.PixelScale.unit
            let originX = size.width / 2 - u * 1.5
            let originY = size.height / 2 - u * 2.5
            for (column, height) in [5, 3, 1].enumerated() {
                let top = originY + CGFloat((5 - height) / 2) * u
                context.fill(Path(CGRect(x: originX + CGFloat(column) * u, y: top, width: u, height: CGFloat(height) * u)),
                             with: .color(AIRPGTheme.Colors.outline))
            }
        }
        .accessibilityHidden(true)
    }
}

/// Thin dusk band under the status bar, dithered into the cream scene area.
struct TopSkyBand: View {
    var body: some View {
        VStack(spacing: 0) {
            AIRPGTheme.Colors.skyMiddle
                .frame(height: AIRPGTheme.PixelScale.unit * 2)
                .background(AIRPGTheme.Colors.skyMiddle.ignoresSafeArea(edges: .top))
            DitherRow(top: AIRPGTheme.Colors.skyMiddle, bottom: AIRPGTheme.Colors.background)
        }
        .accessibilityHidden(true)
    }
}

/// Little stepped tail on the left of the speech bubble, pointing at Wally.
struct BubbleTail: View {
    var body: some View {
        let u = AIRPGTheme.PixelScale.unit
        Canvas(rendersAsynchronously: false) { context, _ in
            // rows of (start column, width) in art pixels; ink outline then paper fill
            let ink: [(Int, Int, Int)] = [(0, 3, 2), (1, 1, 3), (2, 0, 4), (3, 1, 3), (4, 3, 1)]
            for (row, start, width) in ink {
                context.fill(Path(CGRect(x: CGFloat(start) * u, y: CGFloat(row) * u, width: CGFloat(width) * u, height: u)),
                             with: .color(AIRPGTheme.Colors.outline))
            }
            let fill: [(Int, Int, Int)] = [(1, 2, 2), (2, 1, 3), (3, 2, 2)]
            for (row, start, width) in fill {
                context.fill(Path(CGRect(x: CGFloat(start) * u, y: CGFloat(row) * u, width: CGFloat(width) * u, height: u)),
                             with: .color(AIRPGTheme.Colors.surface))
            }
        }
        .frame(width: u * 5, height: u * 5)
        .accessibilityHidden(true)
    }
}

#Preview {
    VStack {
        Spacer()
        DialogueBar(speaker: .gohan, face: PixelArt.wally, dialogue: "Press Train and watch Wally's brain learn!",
                    wallyIdentifier: "w", gohanIdentifier: "g", speakerIdentifier: "s", dialogueIdentifier: "d")
    }
}
