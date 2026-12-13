import SwiftUI

/// Test scene: Pip guesses six apples it has never seen, then meets "Unvaried Pip" (bad data).
/// Visual reference: design/screens/05-test-*.png, design/README.md §8.
struct TestView: View {
    @Bindable var flow: GameFlow

    static let startLine = "New apples I've never seen! Let's see what I learned."
    static let perfectLine = "6 of 6! I learned the idea, not just your examples!"
    static func partialLine(_ score: Int) -> String { "I got \(score) of 6. More good examples would help me learn!" }
    static let badDataLine = "This Pip only ever saw red apples. Now it thinks any clean apple is best!"

    @State private var revealed = false
    @State private var showBadData = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    private var large: Bool { typeSize.isAccessibilitySize }

    private var guesses: [PipGuess] { Exam.guesses(of: flow.brain) }
    private var badGuesses: [PipGuess] { Exam.guesses(of: Self.unvaried) }
    private static let unvaried = Exam.unvariedPip()

    private var score: Int { Exam.score(guesses) }

    private var dialogue: String {
        if showBadData { return Self.badDataLine }
        if revealed { return score == 6 ? Self.perfectLine : Self.partialLine(score) }
        return Self.startLine
    }

    private var pipFace: PixelSprite {
        if showBadData { return PixelArt.pipThinking }
        if revealed && score == 6 { return PixelArt.pipHappy }
        return PixelArt.pip
    }

    var body: some View {
        GeometryReader { proxy in
            if large {
                largeBody(proxy)
            } else {
            let compact = proxy.size.height < 760
            // Bad-data state on phones: both card rows must fit without scrolling (design §8).
            let dense = showBadData && proxy.size.height < 1000
            VStack(spacing: 0) {
                TopSkyBand()

                // Cards start under the band and stay put between states (design README §10).
                ScrollView {
                    VStack(spacing: showBadData ? AIRPGTheme.Spacing.xs : AIRPGTheme.Spacing.m) {
                        if revealed {
                            cardGrid(compact: dense, short: proxy.size.height < AIRPGTheme.ShortPhone.maxHeight)
                            Text("Pip got \(score) of 6 right")
                                .font(AIRPGTheme.Typography.headline)
                                .foregroundStyle(AIRPGTheme.Colors.textPrimary)
                                .accessibilityIdentifier("test.score")
                        } else {
                            MysteryCrate()
                                .frame(maxWidth: .infinity, minHeight: compact ? 200 : 320)
                        }
                    }
                    .padding(.horizontal, AIRPGTheme.Spacing.screen)
                    .padding(.vertical, showBadData ? AIRPGTheme.Spacing.xs : AIRPGTheme.Spacing.m)
                    .frame(maxWidth: AIRPGTheme.Layout.maxContentWidth)
                    .frame(maxWidth: .infinity)
                }
                .scrollBounceBehavior(.basedOnSize)

                // Right above the button row: "What if…?", replaced by the Unvaried row in bad data.
                VStack(spacing: showBadData ? AIRPGTheme.Spacing.s : DialogueLayout.buttonGap) {
                    if revealed {
                        if showBadData { badRow(dense: dense, short: proxy.size.height < AIRPGTheme.ShortPhone.maxHeight) } else { badDataButton }
                    }
                    bottomButton
                }
                .padding(.horizontal, AIRPGTheme.Spacing.screen)
                .padding(.top, AIRPGTheme.Spacing.xs)
                .padding(.bottom, DialogueLayout.buttonGap)
                .frame(maxWidth: AIRPGTheme.Layout.maxContentWidth)
                .frame(maxWidth: .infinity)

                DialogueBar(face: pipFace, dialogue: dialogue,
                            pipIdentifier: "test.pip", dialogueIdentifier: "test.dialogue",
                            pipScale: DialogueLayout.pipScale(proxy.size))
            }
            }
        }
        .background(AIRPGTheme.Colors.background.ignoresSafeArea())
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("test.screen")
    }

    // MARK: Accessibility text sizes (spec 016)

    /// Cards in one column, everything scrolls; the main button stays pinned above the dialogue bar.
    private func largeBody(_ proxy: GeometryProxy) -> some View {
        let margin = AIRPGTheme.Layout.accessibilityMargin
        return VStack(spacing: 0) {
            TopSkyBand()
            ScrollView {
                VStack(spacing: AIRPGTheme.Spacing.m) {
                    if revealed {
                        VStack(spacing: AIRPGTheme.Spacing.s) {
                            ForEach(Array(guesses.enumerated()), id: \.offset) { index, guess in
                                GuessCard(guess: guess, compact: false, large: true)
                                    .accessibilityIdentifier("test.card.\(index)")
                            }
                        }
                        Text("Pip got \(score) of 6 right")
                            .font(AIRPGTheme.Typography.headline)
                            .foregroundStyle(AIRPGTheme.Colors.textPrimary)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("test.score")
                        if showBadData {
                            badRow(dense: false)
                        } else {
                            badDataButton
                        }
                    } else {
                        MysteryCrate()
                            .frame(maxWidth: .infinity, minHeight: 200)
                    }
                }
                .padding(.horizontal, margin)
                .padding(.vertical, AIRPGTheme.Spacing.m)
                .frame(maxWidth: AIRPGTheme.Layout.maxContentWidth)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)

            bottomButton
                .padding(.horizontal, margin)
                .padding(.vertical, AIRPGTheme.Spacing.s)
                .frame(maxWidth: AIRPGTheme.Layout.maxContentWidth)
                .frame(maxWidth: .infinity)

            DialogueBar(face: pipFace, dialogue: dialogue,
                        pipIdentifier: "test.pip", dialogueIdentifier: "test.dialogue",
                        pipScale: DialogueLayout.pipScale(proxy.size, accessibilitySize: true),
                        screenHeight: proxy.size.height)
        }
    }

    // MARK: Cards

    private func cardGrid(compact: Bool, short: Bool = false) -> some View {
        let gap = compact ? AIRPGTheme.Spacing.xs : AIRPGTheme.Spacing.s
        let columns = Array(repeating: GridItem(.flexible(), spacing: gap), count: 3)
        return LazyVGrid(columns: columns, spacing: gap) {
            ForEach(Array(guesses.enumerated()), id: \.offset) { index, guess in
                GuessCard(guess: guess, compact: compact, short: short)
                    .accessibilityIdentifier("test.card.\(index)")
            }
        }
    }

    private func badRow(dense: Bool, short: Bool = false) -> some View {
        VStack(spacing: AIRPGTheme.Spacing.xs) {
            Text("Unvaried Pip got \(Exam.score(badGuesses)) of 6 right")
                .font(AIRPGTheme.Typography.callout)
                .foregroundStyle(AIRPGTheme.Colors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("test.badScore")
            if large {
                VStack(spacing: AIRPGTheme.Spacing.xs) {
                    ForEach(Array(badGuesses.enumerated()), id: \.offset) { index, guess in
                        MiniGuessCard(guess: guess, dense: false, row: true)
                            .accessibilityIdentifier("test.badCard.\(index)")
                    }
                }
            } else {
            HStack(spacing: AIRPGTheme.Spacing.xxs) {
                ForEach(Array(badGuesses.enumerated()), id: \.offset) { index, guess in
                    MiniGuessCard(guess: guess, dense: dense, short: short)
                        .accessibilityIdentifier("test.badCard.\(index)")
                }
            }
            }
        }
    }

    // MARK: Buttons

    private var badDataButton: some View {
        Button { change { showBadData = true } } label: {
            Text("What if my examples were bad?")
                .font(AIRPGTheme.Typography.headline)
                .foregroundStyle(AIRPGTheme.Colors.textPrimary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .buttonStyle(PixelButtonStyle(kind: .secondary))
        .accessibilityLabel("What if my examples were bad?")
        .accessibilityIdentifier("test.badData")
    }

    @ViewBuilder private var bottomButton: some View {
        if !revealed {
            Button { change { revealed = true } } label: {
                Text("Show new apples")
                    .font(AIRPGTheme.Typography.headline)
                    .foregroundStyle(AIRPGTheme.Colors.textPrimary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .buttonStyle(PixelButtonStyle())
            .accessibilityLabel("Show new apples")
            .accessibilityIdentifier("test.reveal")
        } else {
            Button { flow.advance() } label: {
                PixelText("Next", pixelSize: AIRPGTheme.PixelScale.button)
            }
            .buttonStyle(PixelButtonStyle())
            .frame(width: large ? nil : AIRPGTheme.PixelScale.unit * 45)
            .frame(maxWidth: large ? .infinity : nil)
            .accessibilityLabel("Next")
            .accessibilityIdentifier("test.next")
        }
    }

    private func change(_ body: () -> Void) {
        if reduceMotion { body() } else { withAnimation(AIRPGTheme.Motion.snappy, body) }
    }
}

// MARK: - Mystery crate (before the reveal)

/// The crate with three lavender "?" tiles peeking out.
private struct MysteryCrate: View {
    private let scale: CGFloat = 6

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .bottom, spacing: -scale) {
                tile.offset(y: scale)
                tile.zIndex(1)
                tile.offset(y: scale)
            }
            .zIndex(1)
            PixelSpriteView(sprite: PixelArt.crate, pixelSize: scale)
                .offset(y: -scale)
            AIRPGTheme.Colors.surfaceShade
                .frame(width: 16 * scale, height: scale)
                .offset(y: -scale)
        }
        .accessibilityHidden(true)
    }

    private var tile: some View {
        PixelText("?", pixelSize: 3)
            .frame(width: 6 * scale, height: 5 * scale)
            .padding(.bottom, AIRPGTheme.PixelScale.unit)
            .background(
                VStack(spacing: 0) {
                    AIRPGTheme.Colors.skyMiddle
                    AIRPGTheme.Colors.skyTop.frame(height: AIRPGTheme.PixelScale.unit)
                }
            )
            .padding(AIRPGTheme.PixelScale.unit)
            .background(AIRPGTheme.Colors.outline)
    }
}

// MARK: - Guess cards

private func cardLabel(_ guess: PipGuess) -> String {
    "\(guess.apple.spokenDescription). Pip says \(guess.saysBest ? "best" : "not best"), \(guess.confidencePercent)% sure. \(guess.isCorrect ? "Correct" : "Wrong")"
}

/// One new apple: sprite (tint = redness, all one size) above a sand divider, Pip's answer, confidence and ✓/✗ badge.
private struct GuessCard: View {
    let guess: PipGuess
    /// Shorter card (apple 3/4/5 pt per sprite px, about 128 pt tall) used when both rows must fit.
    var compact = false
    /// Spec 016: apple + badge on the left, answer and confidence on the right, text wraps.
    var large = false
    /// iPhone SE at default text size (spec 016 AC11): smaller mark so "Not best" fits.
    var short = false

    var body: some View {
        if large { largeBody } else { defaultBody }
    }

    private var largeBody: some View {
        HStack(alignment: .center, spacing: AIRPGTheme.Spacing.s) {
            VStack(spacing: AIRPGTheme.Spacing.xs) {
                PixelSpriteView(sprite: PixelArt.apple(redness: guess.apple.redness, damage: guess.apple.damage),
                                pixelSize: AIRPGTheme.AppleScale.card)
                PixelSpriteView(sprite: guess.isCorrect ? PixelArt.markYes : PixelArt.markNo, pixelSize: 4)
            }
            VStack(alignment: .leading, spacing: AIRPGTheme.Spacing.xxs) {
                Text(guess.saysBest ? "Best" : "Not best")
                    .font(AIRPGTheme.Typography.headline)
                    .foregroundStyle(AIRPGTheme.Colors.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Text("\(guess.confidencePercent)% sure")
                    .font(AIRPGTheme.Typography.caption)
                    .foregroundStyle(AIRPGTheme.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .pixelPanel(padding: AIRPGTheme.Spacing.xs)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(cardLabel(guess))
    }

    private var defaultBody: some View {
        VStack(alignment: .leading, spacing: compact ? AIRPGTheme.Spacing.xxs : AIRPGTheme.Spacing.xs) {
            PixelSpriteView(sprite: PixelArt.apple(redness: guess.apple.redness, damage: guess.apple.damage),
                            pixelSize: AIRPGTheme.AppleScale.card - (compact ? 1 : 0))
                .frame(maxWidth: .infinity, minHeight: compact ? 56 : 76, alignment: .bottom)
            AIRPGTheme.Colors.surfaceShade.frame(height: AIRPGTheme.PixelScale.unit)
            HStack(alignment: .center, spacing: AIRPGTheme.Spacing.xxs) {
                VStack(alignment: .leading, spacing: AIRPGTheme.Spacing.xxs) {
                    // The scale factor must sit on each Text: on the stack it does not shrink "Not best".
                    Text(guess.saysBest ? "Best" : "Not best")
                        .font(AIRPGTheme.Typography.headline)
                        .foregroundStyle(AIRPGTheme.Colors.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Text("\(guess.confidencePercent)% sure")
                        .font(AIRPGTheme.Typography.caption)
                        .foregroundStyle(AIRPGTheme.Colors.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                Spacer(minLength: 0)
                PixelSpriteView(sprite: guess.isCorrect ? PixelArt.markYes : PixelArt.markNo,
                                pixelSize: short ? AIRPGTheme.ShortPhone.testMarkScale : 4)
            }
        }
        .pixelPanel(padding: AIRPGTheme.Spacing.xs)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(cardLabel(guess))
    }
}

/// Narrow "Unvaried Pip" card: apple, answer and badge. The % is only in the VoiceOver label.
private struct MiniGuessCard: View {
    let guess: PipGuess
    /// On phones the cards are narrower than 56 pt, so the biggest apple is capped to stay inside the frame.
    var dense = false
    /// Spec 016: one row per card (apple, badge, word) instead of a narrow column.
    var row = false
    /// Short phones (iPhone SE): the word wraps to two lines and the mark is drawn smaller, so "Not best" is never cut.
    var short = false

    var body: some View {
        if row { rowBody } else { columnBody }
    }

    private var rowBody: some View {
        HStack(spacing: AIRPGTheme.Spacing.s) {
            PixelSpriteView(sprite: PixelArt.apple(redness: guess.apple.redness, damage: guess.apple.damage),
                            pixelSize: AIRPGTheme.AppleScale.miniCard)
                .frame(height: 48, alignment: .bottom)
            PixelSpriteView(sprite: guess.isCorrect ? PixelArt.markYes : PixelArt.markNo, pixelSize: 4)
            Text(guess.saysBest ? "Best" : "Not best")
                .font(AIRPGTheme.Typography.callout)
                .foregroundStyle(AIRPGTheme.Colors.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .pixelPanel(padding: AIRPGTheme.Spacing.xs)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(cardLabel(guess))
    }

    private var columnBody: some View {
        VStack(spacing: AIRPGTheme.Spacing.xs) {
            PixelSpriteView(sprite: PixelArt.apple(redness: guess.apple.redness, damage: guess.apple.damage),
                            pixelSize: AIRPGTheme.AppleScale.miniCard)
                .frame(height: dense ? 36 : 48, alignment: .bottom)
            Text(guess.saysBest ? "Best" : "Not best")
                .font(.system(.caption2, design: .rounded).weight(.semibold))
                .foregroundStyle(AIRPGTheme.Colors.textPrimary)
                .lineLimit(short ? 2 : 1, reservesSpace: short)
                .minimumScaleFactor(short ? 1 : 0.8)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: short)
                .padding(.horizontal, AIRPGTheme.Spacing.xxs)
            PixelSpriteView(sprite: guess.isCorrect ? PixelArt.markYes : PixelArt.markNo,
                            pixelSize: short ? AIRPGTheme.ShortPhone.testMarkScale : 4)
        }
        .frame(maxWidth: .infinity)
        .pixelPanel(padding: AIRPGTheme.Spacing.xxs)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(cardLabel(guess))
    }
}

#Preview {
    TestView(flow: GameFlow(stage: .test))
}
