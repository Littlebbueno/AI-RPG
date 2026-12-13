import SwiftUI
import UIKit

/// The RPG-style dialogue bar at the bottom of every dialogue scene (spec 006, design README §10):
/// Pip standing on the grass on the left, the paper speech bubble on the right with its tail
/// pointing at Pip's face. The scene's buttons sit 24 pt above it; grass and sand fill the
/// home-indicator area. The bubble is at least Pip's height and grows upward with Dynamic Type.
struct DialogueBar<Accessory: View>: View {
    let face: PixelSprite
    let dialogue: String
    let pipIdentifier: String
    let dialogueIdentifier: String
    /// Pip's pixel scale: 8 on iPhone, 12 on iPad, smaller on short windows (`DialogueLayout.pipScale`).
    var pipScale: CGFloat = AIRPGTheme.PixelScale.large
    /// Called when the bubble is tapped (Teach uses it to advance the intro).
    var onTap: (() -> Void)?
    /// Smaller bubble cap than `LargeText.bubbleMaxFraction` (Train's focus mode on a short phone).
    var bubbleMaxFraction: CGFloat?
    /// Shown at the bubble's bottom-right, next to the text (Teach's "next" arrow).
    @ViewBuilder var accessory: () -> Accessory

    /// Height of the screen, for the bubble's largest height at accessibility text sizes (spec 016).
    var screenHeight: CGFloat?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    private var large: Bool { typeSize.isAccessibilitySize }
    private var hasAccessory: Bool { Accessory.self != EmptyView.self }

    private var pipHeight: CGFloat { CGFloat(PixelArt.pip.height + 1) * pipScale }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .bottom, spacing: AIRPGTheme.Spacing.m) {
                PipIdleView(pixelSize: pipScale, face: face)
                    .accessibilityElement()
                    .accessibilityLabel("Pip, a tiny robot")
                    .accessibilityAddTraits(.isImage)
                    .accessibilityIdentifier(pipIdentifier)

                bubble
                    .padding(.bottom, AIRPGTheme.Spacing.xs)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.leading, large ? AIRPGTheme.Layout.accessibilityMargin : AIRPGTheme.Spacing.s)
            .padding(.trailing, large ? AIRPGTheme.Layout.accessibilityMargin : AIRPGTheme.Spacing.l)
            .frame(maxWidth: DialogueLayout.maxBarWidth)
            .frame(maxWidth: .infinity)

            // Grass starts right under Pip's feet; the sand fills from the grass to the screen edge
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
        Group {
            if large { largeContent } else { defaultContent }
        }
        .frame(minHeight: pipHeight - AIRPGTheme.Spacing.xs - AIRPGTheme.Spacing.m * 2 - AIRPGTheme.Shape.depth)
        .pixelPanel(padding: AIRPGTheme.Spacing.m)
        .overlay(alignment: .topLeading) {
            BubbleTail()
                .offset(x: -AIRPGTheme.PixelScale.unit * 4 + AIRPGTheme.Shape.border,
                        y: min(AIRPGTheme.Spacing.xxl + AIRPGTheme.Spacing.m, pipHeight * 0.38))
        }
        .contentShape(Rectangle())
        .onTapGesture { onTap?() }
        .animation(reduceMotion ? nil : .linear(duration: AIRPGTheme.Motion.tap), value: dialogue)
    }

    private var defaultContent: some View {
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
    }

    // MARK: Accessibility sizes (spec 016)

    /// One text line of the bubble font, so the scrolling viewport can end on a whole line.
    private var lineHeight: CGFloat {
        UIFont.preferredFont(forTextStyle: .body).lineHeight.rounded(.up)
    }

    /// Room for the text inside the bubble: the 42 % cap, less padding, shade and the arrow row.
    private var textViewport: CGFloat {
        let cap = (screenHeight ?? 667) * (bubbleMaxFraction ?? AIRPGTheme.LargeText.bubbleMaxFraction)
        let chrome = AIRPGTheme.Spacing.m * 2 + AIRPGTheme.Shape.depth
            + (hasAccessory ? AIRPGTheme.Layout.minTap + AIRPGTheme.Spacing.xs : 0)
        let lines = max(1, ((cap - chrome) / lineHeight).rounded(.down))
        return lines * lineHeight
    }

    /// The text scrolls when it is taller than the viewport; the "next" arrow keeps its own row below it.
    private var largeContent: some View {
        VStack(alignment: .trailing, spacing: AIRPGTheme.Spacing.xs) {
            BubbleScroll(maxHeight: textViewport) { dialogueText }
                // The scroll view would swallow the text: expose it as the label, like the default bubble does.
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(dialogue)
                .accessibilityIdentifier(dialogueIdentifier)
            accessory()
        }
    }

    private var dialogueText: some View {
        Text(dialogue)
            .font(AIRPGTheme.Typography.body)
            .foregroundStyle(AIRPGTheme.Colors.textPrimary)
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .fixedSize(horizontal: false, vertical: true)
            .id(dialogue)
            .transition(.opacity)
    }
}

extension DialogueBar where Accessory == EmptyView {
    init(face: PixelSprite, dialogue: String, pipIdentifier: String, dialogueIdentifier: String,
         pipScale: CGFloat = AIRPGTheme.PixelScale.large, screenHeight: CGFloat? = nil) {
        self.init(face: face, dialogue: dialogue, pipIdentifier: pipIdentifier,
                  dialogueIdentifier: dialogueIdentifier, pipScale: pipScale, onTap: nil, bubbleMaxFraction: nil,
                  screenHeight: screenHeight) { EmptyView() }
    }
}

/// Scrolling bubble text with a persistent thin dusk bar on the right edge, so it is clear the text
/// continues (the system indicator fades away). The bar only shows when the text overflows (spec 016).
private struct BubbleScroll<Content: View>: View {
    /// Tallest the text area may be; shorter text gets exactly its own height.
    let maxHeight: CGFloat
    @ViewBuilder var content: () -> Content

    @State private var contentHeight: CGFloat = 0
    @State private var offset: CGFloat = 0

    private var overflow: Bool { contentHeight > maxHeight + 0.5 }
    private var height: CGFloat { contentHeight > 0 ? min(contentHeight, maxHeight) : maxHeight }

    var body: some View {
        ScrollView(.vertical) {
            content()
                .padding(.trailing, AIRPGTheme.PixelScale.unit * 2)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollIndicators(.hidden)
        .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y } action: { _, new in offset = new }
        .frame(height: height)
        .overlay(alignment: .topTrailing) { if overflow { bar } }
        .onChange(of: contentHeight) { offset = 0 }
    }

    private var bar: some View {
        let unit = AIRPGTheme.PixelScale.unit
        let thumb = max(unit * 5, (height * height / max(contentHeight, 1) / unit).rounded() * unit)
        let travel = max(contentHeight - height, 1)
        let y = min(max(offset / travel, 0), 1) * (height - thumb)
        return ZStack(alignment: .top) {
            AIRPGTheme.Colors.surfaceShade.frame(width: unit, height: height)
            AIRPGTheme.Colors.textSecondary.frame(width: unit, height: thumb).offset(y: y)
        }
        .frame(width: unit, height: height)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

enum DialogueLayout {
    /// The bar is centred and capped on iPad.
    static let maxBarWidth: CGFloat = 640
    /// Gap between the button row and the bar.
    static let buttonGap: CGFloat = AIRPGTheme.Spacing.l

    /// 12 pt on iPad, 8 pt on iPhone, 4 pt on short phones (iPhone SE, spec 016 AC11), 6 pt on other small windows.
    /// At accessibility text sizes (spec 016) Pip shrinks so the bubble gets the width: 4 on phones, 8 on iPad.
    static func pipScale(_ size: CGSize, accessibilitySize: Bool = false) -> CGFloat {
        if accessibilitySize {
            return size.width < 700 ? AIRPGTheme.LargeText.pipScalePhone : AIRPGTheme.LargeText.pipScalePad
        }
        if size.width >= 700 && size.height >= 900 { return AIRPGTheme.PixelScale.hero }
        if size.height < AIRPGTheme.ShortPhone.maxHeight { return AIRPGTheme.ShortPhone.pipScale }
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

/// Little stepped tail on the left of the speech bubble, pointing at Pip.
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
        DialogueBar(face: PixelArt.pip, dialogue: "Press Train and watch my brain learn!",
                    pipIdentifier: "p", dialogueIdentifier: "d")
    }
}
