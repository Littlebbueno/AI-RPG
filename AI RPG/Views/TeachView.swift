import SwiftUI

/// Teach scene: Pip meets the apples and the player sorts them into "Best" / "Not best".
struct TeachView: View {
    @Bindable var flow: GameFlow

    static let introLines = [
        "Beep! I'm Pip. My brain is brand new… it knows nothing yet.",
        "Help me pick only the best apples! I see two numbers: how red and how damaged.",
        "Tip: the best apples are red and undamaged. Drop each apple in a basket!",
    ]
    static let askLine = "Best apple, or not?"
    static let readyLine = "I think I've got enough examples. Let's train!"

    @State private var introIndex = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    private var large: Bool { typeSize.isAccessibilitySize }
    private var session: TeachingSession { flow.teaching }
    private var inIntro: Bool { introIndex < Self.introLines.count }

    private var dialogue: String {
        if inIntro { return Self.introLines[introIndex] }
        return session.canTrain ? Self.readyLine : Self.askLine
    }

    private var pipFace: PixelSprite {
        if inIntro { return introIndex == 0 ? PixelArt.pip : PixelArt.pipHappy }
        return session.canTrain ? PixelArt.pipHappy : PixelArt.pipThinking
    }

    var body: some View {
        GeometryReader { proxy in
            if large {
                largeBody(proxy)
            } else {
                defaultBody(proxy)
            }
        }
        .background(AIRPGTheme.Colors.background.ignoresSafeArea())
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("teach.screen")
    }

    /// Spec 016: at accessibility text sizes the scene scrolls, the buttons stay pinned above the bubble.
    private func largeBody(_ proxy: GeometryProxy) -> some View {
        VStack(spacing: 0) {
            AIRPGTheme.Colors.skyMiddle
                .frame(height: 1)
                .frame(maxWidth: .infinity)
                .background(AIRPGTheme.Colors.skyMiddle.ignoresSafeArea(edges: .top))
            ScrollView {
                VStack(spacing: 0) {
                    appleStage(compact: true)
                        .padding(.top, AIRPGTheme.Spacing.s)
                        .frame(maxWidth: .infinity)
                        .frame(height: 220)
                        .background(AIRPGTheme.Colors.skyMiddle)
                    DitherRow(top: AIRPGTheme.Colors.skyMiddle, bottom: AIRPGTheme.Colors.grass)
                    GroundStrip().frame(height: AIRPGTheme.PixelScale.unit * 3).clipped()
                    VStack(spacing: AIRPGTheme.Spacing.m) {
                        baskets(compact: true)
                        progress
                    }
                    .padding(.horizontal, AIRPGTheme.Layout.accessibilityMargin)
                    .padding(.vertical, AIRPGTheme.Spacing.m)
                    .frame(maxWidth: AIRPGTheme.Layout.maxContentWidth)
                    .frame(maxWidth: .infinity)
                }
            }
            .scrollBounceBehavior(.basedOnSize)

            actions
                .padding(.horizontal, AIRPGTheme.Layout.accessibilityMargin)
                .padding(.vertical, AIRPGTheme.Spacing.xs)
                .frame(maxWidth: AIRPGTheme.Layout.maxContentWidth)
                .frame(maxWidth: .infinity)

            DialogueBar(face: pipFace, dialogue: dialogue,
                        pipIdentifier: "teach.pip", dialogueIdentifier: "teach.dialogue",
                        pipScale: DialogueLayout.pipScale(proxy.size, accessibilitySize: true),
                        onTap: { if inIntro { nextLine() } },
                        screenHeight: proxy.size.height) {
                if inIntro { nextButton }
            }
        }
    }

    private func defaultBody(_ proxy: GeometryProxy) -> some View {
        let compact = proxy.size.height < 760
        return VStack(spacing: 0) {
                // Orchard sky: the current apple on its stump, down to the grass line.
                appleStage(compact: compact)
                    .padding(.top, AIRPGTheme.Spacing.s)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(AIRPGTheme.Colors.skyMiddle.ignoresSafeArea(edges: .top))
                DitherRow(top: AIRPGTheme.Colors.skyMiddle, bottom: AIRPGTheme.Colors.grass)
                GroundStrip().frame(height: AIRPGTheme.PixelScale.unit * 3).clipped()

                VStack(spacing: compact ? AIRPGTheme.Spacing.s : AIRPGTheme.Spacing.m) {
                    progress
                    baskets(compact: compact)
                    actions
                }
                .padding(.horizontal, AIRPGTheme.Spacing.screen)
                .padding(.top, compact ? AIRPGTheme.Spacing.s : AIRPGTheme.Spacing.m)
                .padding(.bottom, DialogueLayout.buttonGap)
                .frame(maxWidth: AIRPGTheme.Layout.maxContentWidth)
                .frame(maxWidth: .infinity)
                .layoutPriority(1)

                DialogueBar(face: pipFace, dialogue: dialogue,
                            pipIdentifier: "teach.pip", dialogueIdentifier: "teach.dialogue",
                            pipScale: DialogueLayout.pipScale(proxy.size),
                            onTap: { if inIntro { nextLine() } }) {
                    if inIntro { nextButton }
                }
        }
    }

    // MARK: Dialogue "next" arrow (inside the bubble)

    private var nextButton: some View {
        DialogueNextButton(identifier: "teach.dialogueNext", action: nextLine)
    }

    private func nextLine() {
        introIndex = min(introIndex + 1, Self.introLines.count)
    }

    // MARK: Apple on its shelf

    private func appleStage(compact: Bool) -> some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            if let apple = session.currentApple {
                PixelSpriteView(sprite: PixelArt.apple(redness: apple.redness, damage: apple.damage),
                                pixelSize: AIRPGTheme.AppleScale.teach)
                    .accessibilityElement()
                    .accessibilityLabel(apple.spokenDescription)
                    .accessibilityAddTraits(.isImage)
                    .accessibilityIdentifier("teach.apple")
                    .id(apple.id)
                    .transition(reduceMotion ? .identity : .asymmetric(
                        insertion: .move(edge: .top).combined(with: .opacity),
                        removal: .scale(scale: 0.4).combined(with: .opacity)))
            } else {
                PixelText("All sorted!", color: AIRPGTheme.Colors.success, pixelSize: AIRPGTheme.PixelScale.text)
                    .padding(.bottom, AIRPGTheme.Spacing.m)
            }
            Shelf()
        }
        .animation(reduceMotion ? nil : AIRPGTheme.Motion.snappy, value: session.labelled.count)
    }

    // MARK: Progress

    private var progress: some View {
        let total = session.apples.count
        let done = session.labelled.count
        return VStack(spacing: AIRPGTheme.Spacing.xs) {
            HStack(spacing: AIRPGTheme.PixelScale.unit * 2) {
                ForEach(0..<total, id: \.self) { index in
                    ProgressPip(filled: index < done)
                }
            }
            .accessibilityHidden(true)
            Text("\(done) of \(total) apples sorted")
                .font(AIRPGTheme.Typography.caption)
                .foregroundStyle(AIRPGTheme.Colors.textPrimary)
                .multilineTextAlignment(large ? .center : .leading)
                .fixedSize(horizontal: false, vertical: large)
                .accessibilityIdentifier("teach.progress")
        }
    }

    // MARK: Baskets

    private func baskets(compact: Bool) -> some View {
        let enabled = !inIntro && !session.isFinished
        return HStack(spacing: AIRPGTheme.Spacing.m) {
            BasketButton(title: "Best", container: PixelArt.basket,
                         sorted: session.labelled.filter(\.saidBest).map(\.apple),
                         compact: compact) { sort(best: true) }
                .accessibilityIdentifier("teach.best")
            BasketButton(title: "Not best", container: PixelArt.crate,
                         sorted: session.labelled.filter { !$0.saidBest }.map(\.apple),
                         compact: compact) { sort(best: false) }
                .accessibilityIdentifier("teach.notBest")
        }
        .disabled(!enabled)
    }

    private func sort(best: Bool) {
        flow.teaching.label(best: best)
    }

    // MARK: Undo / Train

    @ViewBuilder private var actions: some View {
        // At accessibility sizes the buttons stack when they do not fit side by side (spec 016).
        if large {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: AIRPGTheme.Spacing.m) { undoButton; trainButton }
                VStack(spacing: AIRPGTheme.Spacing.xs) { undoButton; trainButton }
            }
        } else {
            HStack(spacing: AIRPGTheme.Spacing.m) { undoButton; trainButton }
        }
    }

    private var undoButton: some View {
        Button { flow.teaching.undo() } label: {
            PixelText("Undo", pixelSize: AIRPGTheme.PixelScale.button)
        }
        .buttonStyle(PixelButtonStyle(kind: .secondary))
        .frame(maxWidth: large ? .infinity : 140)
        .disabled(session.labelled.isEmpty || inIntro)
        .accessibilityLabel("Undo")
        .accessibilityIdentifier("teach.undo")
    }

    private var trainButton: some View {
        Button { flow.advance() } label: {
            PixelText("Train Pip", pixelSize: AIRPGTheme.PixelScale.button)
        }
        .buttonStyle(PixelButtonStyle())
        .disabled(!session.canTrain)
        .accessibilityLabel("Train Pip")
        .accessibilityIdentifier("teach.train")
    }
}

// MARK: - Small pieces

/// Basket/crate button: the container sprite with the last sorted apples peeking out, and a pixel label.
private struct BasketButton: View {
    let title: String
    let container: PixelSprite
    let sorted: [Apple]
    let compact: Bool
    let action: () -> Void

    private var containerScale: CGFloat { compact ? AIRPGTheme.PixelScale.sprite : AIRPGTheme.PixelScale.sprite + AIRPGTheme.PixelScale.unit }

    var body: some View {
        Button(action: action) {
            VStack(spacing: AIRPGTheme.Spacing.xs) {
                ZStack(alignment: .bottom) {
                    PixelSpriteView(sprite: container, pixelSize: containerScale)
                    HStack(spacing: -AIRPGTheme.PixelScale.unit * 2) {
                        ForEach(sorted.suffix(3)) { apple in
                            PixelSpriteView(sprite: PixelArt.apple(redness: apple.redness, damage: apple.damage),
                                            pixelSize: AIRPGTheme.PixelScale.icon)
                        }
                    }
                    .offset(y: -containerScale * 5)
                }
                .frame(height: compact ? 72 : 104, alignment: .bottom)
                PixelText(title, pixelSize: AIRPGTheme.PixelScale.button)
            }
            .padding(.vertical, compact ? AIRPGTheme.Spacing.xs : AIRPGTheme.Spacing.s)
        }
        .buttonStyle(PixelButtonStyle(kind: .secondary))
        .accessibilityLabel(title)
        .accessibilityValue(sorted.isEmpty ? "" : "\(sorted.count) apples")
    }
}

/// Wooden shelf the current apple sits on.
private struct Shelf: View {
    var body: some View {
        VStack(spacing: 0) {
            AIRPGTheme.Palette.ink.frame(height: AIRPGTheme.PixelScale.unit)
            AIRPGTheme.Palette.wood.frame(height: AIRPGTheme.PixelScale.unit * 2)
            AIRPGTheme.Palette.woodDark.frame(height: AIRPGTheme.PixelScale.unit * 2)
                .padding(.horizontal, AIRPGTheme.PixelScale.unit * 2)
        }
        .frame(width: 144)
        .accessibilityHidden(true)
    }
}

/// One square in the 12-step progress bar.
private struct ProgressPip: View {
    let filled: Bool
    var body: some View {
        Rectangle()
            .fill(AIRPGTheme.Colors.outline)
            .frame(width: 16, height: 16)
            .overlay {
                Rectangle()
                    .fill(filled ? AIRPGTheme.Colors.primary : AIRPGTheme.Colors.background)
                    .padding(AIRPGTheme.PixelScale.unit)
            }
    }
}

#Preview {
    TeachView(flow: GameFlow(stage: .teach))
}
