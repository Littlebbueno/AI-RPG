import SwiftUI

/// Test scene: Wally guesses six tomatoes it has never seen, then meets "Unvaried Wally" (bad data).
/// Visual reference: design/screens/05-test-*.png, design/README.md §8.
struct TestView: View {
    @Bindable var flow: GameFlow

    static let startLine = "New tomatoes I've never seen! Let's see what I learned."
    static let perfectLine = "6 of 6! I learned the idea, not just your examples!"
    static func partialLine(_ score: Int) -> String { "I got \(score) of 6. More good examples would help me learn!" }
    static let badDataLine = "This Wally never saw a tomato with holes. Now it calls holey ones good!"
    static let startSpeaker: Speaker = .wally
    static let perfectSpeaker: Speaker = .wally
    static let partialSpeaker: Speaker = .wally
    static let badDataSpeaker: Speaker = .gohan

    @State private var revealed = false
    @State private var showBadData = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var guesses: [WallyGuess] { Exam.guesses(of: flow.brain) }
    private var badGuesses: [WallyGuess] { Exam.guesses(of: Self.unvaried) }
    private static let unvaried = Exam.unvariedWally()

    private var score: Int { Exam.score(guesses) }

    private var dialogue: String {
        if showBadData { return Self.badDataLine }
        if revealed { return score == 6 ? Self.perfectLine : Self.partialLine(score) }
        return Self.startLine
    }

    private var speaker: Speaker {
        if showBadData { return Self.badDataSpeaker }
        if revealed { return score == 6 ? Self.perfectSpeaker : Self.partialSpeaker }
        return Self.startSpeaker
    }

    private var wallyFace: PixelSprite {
        if showBadData { return PixelArt.wallyThinking }
        if revealed && score == 6 { return PixelArt.wallyHappy }
        return PixelArt.wally
    }

    var body: some View {
        GeometryReader { proxy in
            let compact = proxy.size.height < 760
            // Bad-data state on phones: both card rows must fit without scrolling (design §8).
            let dense = showBadData && proxy.size.height < 1000
            VStack(spacing: 0) {
                TopSkyBand()

                // Cards start under the band and stay put between states (design README §10).
                ScrollView {
                    VStack(spacing: showBadData ? AIRPGTheme.Spacing.xs : AIRPGTheme.Spacing.m) {
                        if revealed {
                            cardGrid(compact: dense)
                            Text("Wally got \(score) of 6 right")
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
                        if showBadData { badRow(dense: dense) } else { badDataButton }
                    }
                    bottomButton
                }
                .padding(.horizontal, AIRPGTheme.Spacing.screen)
                .padding(.top, AIRPGTheme.Spacing.xs)
                .padding(.bottom, DialogueLayout.buttonGap)
                .frame(maxWidth: AIRPGTheme.Layout.maxContentWidth)
                .frame(maxWidth: .infinity)

                DialogueBar(speaker: speaker, face: wallyFace, gohanFace: PixelArt.gohanPortraitThinking,
                            dialogue: dialogue,
                            wallyIdentifier: "test.wally", gohanIdentifier: "test.gohan",
                            speakerIdentifier: "test.speaker", dialogueIdentifier: "test.dialogue",
                            wallyScale: DialogueLayout.wallyScale(proxy.size))
            }
        }
        .background(AIRPGTheme.Colors.background.ignoresSafeArea())
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("test.screen")
    }

    // MARK: Cards

    private func cardGrid(compact: Bool) -> some View {
        let gap = compact ? AIRPGTheme.Spacing.xs : AIRPGTheme.Spacing.s
        let columns = Array(repeating: GridItem(.flexible(), spacing: gap), count: 3)
        return LazyVGrid(columns: columns, spacing: gap) {
            ForEach(Array(guesses.enumerated()), id: \.offset) { index, guess in
                GuessCard(guess: guess, compact: compact)
                    .accessibilityIdentifier("test.card.\(index)")
            }
        }
    }

    private func badRow(dense: Bool) -> some View {
        VStack(spacing: AIRPGTheme.Spacing.xs) {
            Text("Unvaried Wally got \(Exam.score(badGuesses)) of 6 right")
                .font(AIRPGTheme.Typography.callout)
                .foregroundStyle(AIRPGTheme.Colors.textSecondary)
                .accessibilityIdentifier("test.badScore")
            HStack(spacing: AIRPGTheme.Spacing.xxs) {
                ForEach(Array(badGuesses.enumerated()), id: \.offset) { index, guess in
                    MiniGuessCard(guess: guess, dense: dense)
                        .accessibilityIdentifier("test.badCard.\(index)")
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
        }
        .buttonStyle(PixelButtonStyle(kind: .secondary))
        .accessibilityLabel("What if my examples were bad?")
        .accessibilityIdentifier("test.badData")
    }

    @ViewBuilder private var bottomButton: some View {
        if !revealed {
            Button { change { revealed = true } } label: {
                Text("Show new tomatoes")
                    .font(AIRPGTheme.Typography.headline)
                    .foregroundStyle(AIRPGTheme.Colors.textPrimary)
            }
            .buttonStyle(PixelButtonStyle())
            .accessibilityLabel("Show new tomatoes")
            .accessibilityIdentifier("test.reveal")
        } else {
            Button { flow.advance() } label: {
                PixelText("Next", pixelSize: AIRPGTheme.PixelScale.icon)
            }
            .buttonStyle(PixelButtonStyle())
            .frame(width: AIRPGTheme.PixelScale.unit * 45)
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

private func cardLabel(_ guess: WallyGuess) -> String {
    "\(guess.tomato.spokenDescription). Wally says \(guess.saysRipe ? "good" : "bad"), \(guess.confidencePercent)% sure. \(guess.isCorrect ? "Correct" : "Wrong")"
}

/// One new tomato: sprite (tint = redness, scale = size) above a sand divider, Wally's answer, confidence and ✓/✗ badge.
private struct GuessCard: View {
    let guess: WallyGuess
    /// Shorter card (tomato 3/4/5 pt per sprite px, about 128 pt tall) used when both rows must fit.
    var compact = false

    var body: some View {
        VStack(alignment: .leading, spacing: compact ? AIRPGTheme.Spacing.xxs : AIRPGTheme.Spacing.xs) {
            PixelSpriteView(sprite: PixelArt.tomato(redness: guess.tomato.redness, holes: guess.tomato.holes),
                            pixelSize: AIRPGTheme.TomatoScale.forCard(guess.tomato.size) - (compact ? 1 : 0))
                .frame(maxWidth: .infinity, minHeight: compact ? 56 : 76, alignment: .bottom)
            AIRPGTheme.Colors.surfaceShade.frame(height: AIRPGTheme.PixelScale.unit)
            HStack(alignment: .center, spacing: AIRPGTheme.Spacing.xxs) {
                VStack(alignment: .leading, spacing: AIRPGTheme.Spacing.xxs) {
                    Text(guess.saysRipe ? "Good" : "Bad")
                        .font(AIRPGTheme.Typography.headline)
                        .foregroundStyle(AIRPGTheme.Colors.textPrimary)
                    Text("\(guess.confidencePercent)% sure")
                        .font(AIRPGTheme.Typography.caption)
                        .foregroundStyle(AIRPGTheme.Colors.textSecondary)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                Spacer(minLength: 0)
                PixelSpriteView(sprite: guess.isCorrect ? PixelArt.markYes : PixelArt.markNo, pixelSize: 4)
            }
        }
        .pixelPanel(padding: AIRPGTheme.Spacing.xs)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(cardLabel(guess))
    }
}

/// Narrow "Unvaried Wally" card: tomato, answer and badge. The % is only in the VoiceOver label.
private struct MiniGuessCard: View {
    let guess: WallyGuess
    /// On phones the cards are narrower than 56 pt, so the biggest tomato is capped to stay inside the frame.
    var dense = false

    var body: some View {
        VStack(spacing: AIRPGTheme.Spacing.xs) {
            PixelSpriteView(sprite: PixelArt.tomato(redness: guess.tomato.redness, holes: guess.tomato.holes),
                            pixelSize: min(AIRPGTheme.TomatoScale.forMiniCard(guess.tomato.size), dense ? 3 : 4))
                .frame(height: dense ? 36 : 48, alignment: .bottom)
            Text(guess.saysRipe ? "Good" : "Bad")
                .font(.system(.caption2, design: .rounded).weight(.semibold))
                .foregroundStyle(AIRPGTheme.Colors.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .padding(.horizontal, AIRPGTheme.Spacing.xxs)
            PixelSpriteView(sprite: guess.isCorrect ? PixelArt.markYes : PixelArt.markNo, pixelSize: 4)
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
