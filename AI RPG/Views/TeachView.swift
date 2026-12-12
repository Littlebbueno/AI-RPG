import SwiftUI

/// Teach scene: Wally meets the tomatoes and the player sorts them into "Good" / "Bad".
struct TeachView: View {
    @Bindable var flow: GameFlow

    static let introLines = [
        "Beep! I'm ready to learn. Which tomatoes are good?",
        "Look at each tomato: how red it is, how big it is, and whether it has holes.",
        "Good tomatoes are red, big and have no holes. Drop each tomato in a basket!",
    ]
    /// Who says each intro line (parallel to `introLines`).
    static let introSpeakers: [Speaker] = [.wally, .gohan, .gohan]
    static let askLine = "Good or bad?"
    static let askSpeaker: Speaker = .gohan
    static let readyLine = "I think I've got enough examples. Let's train!"
    static let readySpeaker: Speaker = .wally

    @State private var introIndex: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(flow: GameFlow) {
        self.flow = flow
        _introIndex = State(initialValue: flow.skipsTeachIntro ? Self.introLines.count : 0)
    }

    private var session: TeachingSession { flow.teaching }
    private var inIntro: Bool { introIndex < Self.introLines.count }

    private var dialogue: String {
        if inIntro { return Self.introLines[introIndex] }
        return session.canTrain ? Self.readyLine : Self.askLine
    }

    /// Gohan's mood: happy on "Good tomatoes are red, big and have no holes", talking otherwise.
    private var gohanFace: PixelSprite {
        inIntro && introIndex == 2 ? PixelArt.gohanPortraitHappy : PixelArt.gohanPortraitTalk
    }

    private var speaker: Speaker {
        if inIntro { return Self.introSpeakers[introIndex] }
        return session.canTrain ? Self.readySpeaker : Self.askSpeaker
    }

    private var wallyFace: PixelSprite {
        if inIntro { return introIndex == 0 ? PixelArt.wally : PixelArt.wallyHappy }
        return session.canTrain ? PixelArt.wallyHappy : PixelArt.wallyThinking
    }

    var body: some View {
        GeometryReader { proxy in
            let compact = proxy.size.height < 760
            let narrow = proxy.size.width < 420
            VStack(spacing: 0) {
                // TomatoField sky: the current tomato on its stump, down to the grass line.
                tomatoStage(compact: compact)
                    .padding(.top, AIRPGTheme.Spacing.s)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(AIRPGTheme.Colors.skyMiddle.ignoresSafeArea(edges: .top))
                DitherRow(top: AIRPGTheme.Colors.skyMiddle, bottom: AIRPGTheme.Colors.grass)
                GroundStrip().frame(height: AIRPGTheme.PixelScale.unit * 3).clipped()

                VStack(spacing: compact ? AIRPGTheme.Spacing.s : AIRPGTheme.Spacing.m) {
                    progress
                    baskets(compact: compact, narrow: narrow)
                    actions(narrow: narrow)
                }
                .padding(.horizontal, AIRPGTheme.Spacing.screen)
                .padding(.top, compact ? AIRPGTheme.Spacing.s : AIRPGTheme.Spacing.m)
                .padding(.bottom, DialogueLayout.buttonGap)
                .frame(maxWidth: AIRPGTheme.Layout.maxContentWidth)
                .frame(maxWidth: .infinity)
                .layoutPriority(1)

                DialogueBar(speaker: speaker, face: wallyFace, gohanFace: gohanFace, dialogue: dialogue,
                            wallyIdentifier: "teach.wally", gohanIdentifier: "teach.gohan",
                            speakerIdentifier: "teach.speaker", dialogueIdentifier: "teach.dialogue",
                            wallyScale: DialogueLayout.wallyScale(proxy.size),
                            onTap: { if inIntro { nextLine() } }) {
                    if inIntro { nextButton }
                }
            }
        }
        .background(AIRPGTheme.Colors.background.ignoresSafeArea())
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("teach.screen")
    }

    // MARK: Dialogue "next" arrow (inside the bubble)

    private var nextButton: some View {
        DialogueNextButton(identifier: "teach.dialogueNext", action: nextLine)
    }

    private func nextLine() {
        introIndex = min(introIndex + 1, Self.introLines.count)
    }

    // MARK: Tomato on its shelf

    private func tomatoStage(compact: Bool) -> some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            if let tomato = session.currentTomato {
                PixelSpriteView(sprite: PixelArt.tomato(redness: tomato.redness, holes: tomato.holes),
                                pixelSize: AIRPGTheme.TomatoScale.forSize(tomato.size))
                    .accessibilityElement()
                    .accessibilityLabel(tomato.spokenDescription)
                    .accessibilityAddTraits(.isImage)
                    .accessibilityIdentifier("teach.tomato")
                    .id(tomato.id)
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
        let total = session.tomatoes.count
        let done = session.labelled.count
        return VStack(spacing: AIRPGTheme.Spacing.xs) {
            HStack(spacing: AIRPGTheme.PixelScale.unit * 2) {
                ForEach(0..<total, id: \.self) { index in
                    ProgressWally(filled: index < done)
                }
            }
            .accessibilityHidden(true)
            Text("\(done) of \(total) tomatoes sorted")
                .font(AIRPGTheme.Typography.caption)
                .foregroundStyle(AIRPGTheme.Colors.textPrimary)
                .accessibilityIdentifier("teach.progress")
        }
    }

    // MARK: Baskets

    private func baskets(compact: Bool, narrow: Bool) -> some View {
        let enabled = !inIntro && !session.isFinished
        return HStack(spacing: AIRPGTheme.Spacing.m) {
            BasketButton(title: "Good", container: PixelArt.basket,
                         sorted: session.labelled.filter(\.saidRipe).map(\.tomato),
                         compact: compact, narrow: narrow) { sort(ripe: true) }
                .accessibilityIdentifier("teach.ripe")
            BasketButton(title: "Bad", container: PixelArt.crate,
                         sorted: session.labelled.filter { !$0.saidRipe }.map(\.tomato),
                         compact: compact, narrow: narrow) { sort(ripe: false) }
                .accessibilityIdentifier("teach.notYet")
        }
        .disabled(!enabled)
    }

    private func sort(ripe: Bool) {
        flow.teaching.label(ripe: ripe)
    }

    // MARK: Undo / Train

    /// On narrow phones (iPhone 17) Undo keeps its natural width: with its 140 pt cap it took more than its share
    /// and "Train Wally" pushed the whole screen sideways.
    private func actions(narrow: Bool) -> some View {
        HStack(spacing: AIRPGTheme.Spacing.m) {
            Button { flow.teaching.undo() } label: {
                PixelText("Undo", pixelSize: AIRPGTheme.PixelScale.icon)
            }
            .buttonStyle(PixelButtonStyle(kind: .secondary))
            .frame(maxWidth: narrow ? nil : 140)
            .fixedSize(horizontal: narrow, vertical: false)
            .disabled(session.labelled.isEmpty || inIntro)
            .accessibilityLabel("Undo")
            .accessibilityIdentifier("teach.undo")

            Button { flow.advance() } label: {
                PixelText("Train Wally", pixelSize: AIRPGTheme.PixelScale.icon)
            }
            .buttonStyle(PixelButtonStyle())
            .disabled(!session.canTrain)
            .accessibilityLabel("Train Wally")
            .accessibilityIdentifier("teach.train")
        }
    }
}

// MARK: - Small pieces

/// Basket/crate button: the container sprite with the last sorted tomatoes peeking out, and a pixel label.
private struct BasketButton: View {
    let title: String
    let container: PixelSprite
    let sorted: [Tomato]
    let compact: Bool
    /// Phone width under 420 pt: the container sprite drops a size so two baskets fit in a row.
    let narrow: Bool
    let action: () -> Void

    private var containerScale: CGFloat { compact || narrow ? AIRPGTheme.PixelScale.sprite : AIRPGTheme.PixelScale.sprite + AIRPGTheme.PixelScale.unit }

    var body: some View {
        Button(action: action) {
            VStack(spacing: AIRPGTheme.Spacing.xs) {
                ZStack(alignment: .bottom) {
                    PixelSpriteView(sprite: container, pixelSize: containerScale)
                    HStack(spacing: -AIRPGTheme.PixelScale.unit * 2) {
                        ForEach(sorted.suffix(3)) { tomato in
                            PixelSpriteView(sprite: PixelArt.tomato(redness: tomato.redness, holes: tomato.holes),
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
        .accessibilityValue(sorted.isEmpty ? "" : "\(sorted.count) tomatoes")
    }
}

/// Wooden shelf the current tomato sits on.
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
private struct ProgressWally: View {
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
