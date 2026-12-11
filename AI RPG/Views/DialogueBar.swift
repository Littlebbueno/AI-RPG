import SwiftUI

/// The RPG-style dialogue bar at the bottom of every dialogue scene (spec 006, design README §10):
/// Wally standing on the grass on the left, the paper speech bubble on the right with its tail
/// pointing at Wally's face. The scene's buttons sit 24 pt above it; grass and sand fill the
/// home-indicator area. The bubble is at least Wally's height and grows upward with Dynamic Type.
struct DialogueBar<Accessory: View>: View {
    let face: PixelSprite
    let dialogue: String
    let wallyIdentifier: String
    let dialogueIdentifier: String
    /// Wally's pixel scale: 8 on iPhone, 12 on iPad, smaller on short windows (`DialogueLayout.wallyScale`).
    var wallyScale: CGFloat = AIRPGTheme.PixelScale.large
    /// Called when the bubble is tapped (Teach uses it to advance the intro).
    var onTap: (() -> Void)?
    /// Shown at the bubble's bottom-right, next to the text (Teach's "next" arrow).
    @ViewBuilder var accessory: () -> Accessory

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var wallyHeight: CGFloat { CGFloat(PixelArt.wally.height + 1) * wallyScale }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .bottom, spacing: AIRPGTheme.Spacing.m) {
                WallyIdleView(pixelSize: wallyScale, face: face)
                    .accessibilityElement()
                    .accessibilityLabel("Wally, a tiny robot")
                    .accessibilityAddTraits(.isImage)
                    .accessibilityIdentifier(wallyIdentifier)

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
    init(face: PixelSprite, dialogue: String, wallyIdentifier: String, dialogueIdentifier: String,
         wallyScale: CGFloat = AIRPGTheme.PixelScale.large) {
        self.init(face: face, dialogue: dialogue, wallyIdentifier: wallyIdentifier,
                  dialogueIdentifier: dialogueIdentifier, wallyScale: wallyScale, onTap: nil) { EmptyView() }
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
        DialogueBar(face: PixelArt.wally, dialogue: "Press Train and watch my brain learn!",
                    wallyIdentifier: "p", dialogueIdentifier: "d")
    }
}
