import SwiftUI

/// Teach scene: Pip meets the apples and the player sorts them into "Ripe" / "Not yet".
struct TeachView: View {
    @Bindable var flow: GameFlow

    static let introLines = [
        "Beep! I'm Pip. My brain is brand new… it knows nothing yet.",
        "Can you teach me which apples are ripe?",
        "Tip: ripe apples are red and big. Drop each apple in a basket!",
    ]
    static let askLine = "Ripe or not yet?"
    static let readyLine = "I think I've got enough examples. Let's train!"

    @State private var introIndex = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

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
            let compact = proxy.size.height < 760
            VStack(spacing: 0) {
                header(compact: compact)
                    .background(AIRPGTheme.Colors.skyMiddle.ignoresSafeArea(edges: .top))
                DitherRow(top: AIRPGTheme.Colors.skyMiddle, bottom: AIRPGTheme.Colors.grass)
                GroundStrip().frame(height: AIRPGTheme.PixelScale.unit * 3).clipped()

                VStack(spacing: compact ? AIRPGTheme.Spacing.s : AIRPGTheme.Spacing.m) {
                    appleStage(compact: compact)
                        .frame(maxHeight: .infinity)
                    progress
                    baskets(compact: compact)
                    actions
                }
                .padding(.horizontal, AIRPGTheme.Spacing.screen)
                .padding(.vertical, AIRPGTheme.Spacing.m)
                .frame(maxWidth: AIRPGTheme.Layout.maxContentWidth)
                .frame(maxWidth: .infinity)
                .background(AIRPGTheme.Colors.background)

                GroundStrip()
                    .frame(height: AIRPGTheme.PixelScale.unit * 8)
                    .ignoresSafeArea(edges: .bottom)
            }
        }
        .background(AIRPGTheme.Colors.background.ignoresSafeArea())
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("teach.screen")
    }

    // MARK: Header: Pip + speech bubble

    private func header(compact: Bool) -> some View {
        HStack(alignment: .top, spacing: AIRPGTheme.Spacing.s) {
            PipIdleView(pixelSize: compact ? AIRPGTheme.PixelScale.sprite : AIRPGTheme.PixelScale.large,
                        face: pipFace)
                .accessibilityElement()
                .accessibilityLabel("Pip, a tiny robot")
                .accessibilityAddTraits(.isImage)
                .accessibilityIdentifier("teach.pip")

            speechBubble
        }
        .padding(.horizontal, AIRPGTheme.Spacing.screen)
        .padding(.top, AIRPGTheme.Spacing.s)
        .padding(.bottom, AIRPGTheme.Spacing.xs)
        .frame(maxWidth: AIRPGTheme.Layout.maxContentWidth)
        .frame(maxWidth: .infinity)
    }

    private var speechBubble: some View {
        VStack(alignment: .trailing, spacing: AIRPGTheme.Spacing.xs) {
            Text(dialogue)
                .font(AIRPGTheme.Typography.body)
                .foregroundStyle(AIRPGTheme.Colors.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("teach.dialogue")
                .id(dialogue)
                .transition(.opacity)

            if inIntro {
                Button(action: nextLine) {
                    NextArrow()
                        .frame(width: AIRPGTheme.Layout.minTap, height: AIRPGTheme.Layout.minTap)
                        .background(PixelPanelBackground(fill: AIRPGTheme.Colors.primary,
                                                         shade: AIRPGTheme.Colors.primaryShade))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Next")
                .accessibilityIdentifier("teach.dialogueNext")
            }
        }
        .frame(maxWidth: .infinity, minHeight: 96, alignment: .topLeading)
        .pixelPanel()
        .overlay(alignment: .topLeading) {
            BubbleTail()
                .offset(x: -AIRPGTheme.PixelScale.unit * 4 + AIRPGTheme.Shape.border, y: AIRPGTheme.Spacing.l)
        }
        .contentShape(Rectangle())
        .onTapGesture { if inIntro { nextLine() } }
        .animation(reduceMotion ? nil : .linear(duration: AIRPGTheme.Motion.tap), value: dialogue)
    }

    private func nextLine() {
        introIndex = min(introIndex + 1, Self.introLines.count)
    }

    // MARK: Apple on its shelf

    private func appleStage(compact: Bool) -> some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            if let apple = session.currentApple {
                PixelSpriteView(sprite: PixelArt.apple(redness: apple.redness),
                                pixelSize: AIRPGTheme.AppleScale.forSize(apple.size))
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
                .accessibilityIdentifier("teach.progress")
        }
    }

    // MARK: Baskets

    private func baskets(compact: Bool) -> some View {
        let enabled = !inIntro && !session.isFinished
        return HStack(spacing: AIRPGTheme.Spacing.m) {
            BasketButton(title: "Ripe", container: PixelArt.basket,
                         sorted: session.labelled.filter(\.saidRipe).map(\.apple),
                         compact: compact) { sort(ripe: true) }
                .accessibilityIdentifier("teach.ripe")
            BasketButton(title: "Not yet", container: PixelArt.crate,
                         sorted: session.labelled.filter { !$0.saidRipe }.map(\.apple),
                         compact: compact) { sort(ripe: false) }
                .accessibilityIdentifier("teach.notYet")
        }
        .disabled(!enabled)
    }

    private func sort(ripe: Bool) {
        flow.teaching.label(ripe: ripe)
    }

    // MARK: Undo / Train

    private var actions: some View {
        HStack(spacing: AIRPGTheme.Spacing.m) {
            Button { flow.teaching.undo() } label: {
                PixelText("Undo", pixelSize: AIRPGTheme.PixelScale.icon)
            }
            .buttonStyle(PixelButtonStyle(kind: .secondary))
            .frame(maxWidth: 140)
            .disabled(session.labelled.isEmpty || inIntro)
            .accessibilityLabel("Undo")
            .accessibilityIdentifier("teach.undo")

            Button { flow.advance() } label: {
                PixelText("Train Pip", pixelSize: AIRPGTheme.PixelScale.icon)
            }
            .buttonStyle(PixelButtonStyle())
            .disabled(!session.canTrain)
            .accessibilityLabel("Train Pip")
            .accessibilityIdentifier("teach.train")
        }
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
                            PixelSpriteView(sprite: PixelArt.apple(redness: apple.redness),
                                            pixelSize: AIRPGTheme.PixelScale.icon)
                        }
                    }
                    .offset(y: -containerScale * 5)
                }
                .frame(height: compact ? 72 : 104, alignment: .bottom)
                PixelText(title, pixelSize: AIRPGTheme.PixelScale.icon)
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

/// Pixel "play" arrow for the dialogue Next button.
private struct NextArrow: View {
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

/// Little stepped tail on the left of the speech bubble, pointing at Pip.
private struct BubbleTail: View {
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
    TeachView(flow: GameFlow(stage: .teach))
}
