import SwiftUI

/// Test scene: Pip guesses six apples it has never seen, then meets "Unvaried Pip" (bad data).
struct TestView: View {
    @Bindable var flow: GameFlow

    static let startLine = "New apples I've never seen! Let's see what I learned."
    static let perfectLine = "6 of 6! I learned the idea, not just your examples!"
    static func partialLine(_ score: Int) -> String { "I got \(score) of 6. More good examples would help me learn!" }
    static let badDataLine = "This Pip only ever saw red apples. Now it thinks big means ripe!"

    @State private var revealed = false
    @State private var showBadData = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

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
        if showBadData { return PixelArt.pipConfused }
        if revealed { return score == 6 ? PixelArt.pipHappy : PixelArt.pipThinking }
        return PixelArt.pip
    }

    var body: some View {
        GeometryReader { proxy in
            let compact = proxy.size.height < 760
            VStack(spacing: 0) {
                SpeechHeader(face: pipFace, dialogue: dialogue,
                             pipIdentifier: "test.pip", dialogueIdentifier: "test.dialogue", compact: compact)

                ScrollViewReader { scroller in
                    ScrollView {
                        VStack(spacing: AIRPGTheme.Spacing.m) {
                            if revealed {
                                cardGrid
                                Text("Pip got \(score) of 6 right")
                                    .font(AIRPGTheme.Typography.headline)
                                    .foregroundStyle(AIRPGTheme.Colors.textPrimary)
                                    .accessibilityIdentifier("test.score")
                            } else {
                                mysteryCrates
                            }
                            if showBadData {
                                badRow.id("bad")
                            }
                        }
                        .padding(.horizontal, AIRPGTheme.Spacing.screen)
                        .padding(.vertical, AIRPGTheme.Spacing.m)
                        .frame(maxWidth: AIRPGTheme.Layout.maxContentWidth)
                        .frame(maxWidth: .infinity)
                    }
                    .onChange(of: showBadData) { _, shown in
                        guard shown else { return }
                        // Wait one layout pass so the new row has its final size before scrolling to it.
                        Task { @MainActor in
                            try? await Task.sleep(for: .milliseconds(80))
                            if reduceMotion { scroller.scrollTo("bad", anchor: .bottom) }
                            else { withAnimation(AIRPGTheme.Motion.snappy) { scroller.scrollTo("bad", anchor: .bottom) } }
                        }
                    }
                }

                actions
                    .padding(.horizontal, AIRPGTheme.Spacing.screen)
                    .padding(.vertical, AIRPGTheme.Spacing.s)
                    .frame(maxWidth: AIRPGTheme.Layout.maxContentWidth)
                    .frame(maxWidth: .infinity)

                GroundStrip()
                    .frame(height: AIRPGTheme.PixelScale.unit * 4)
                    .ignoresSafeArea(edges: .bottom)
            }
        }
        .background(AIRPGTheme.Colors.background.ignoresSafeArea())
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("test.screen")
    }

    // MARK: Before reveal

    private var mysteryCrates: some View {
        HStack(alignment: .bottom, spacing: AIRPGTheme.Spacing.s) {
            ForEach(0..<3, id: \.self) { _ in
                PixelSpriteView(sprite: PixelArt.crate, pixelSize: AIRPGTheme.PixelScale.sprite)
            }
        }
        .padding(.top, AIRPGTheme.Spacing.xl)
        .accessibilityHidden(true)
    }

    // MARK: Cards

    private var cardGrid: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: AIRPGTheme.Spacing.s), count: 3)
        return LazyVGrid(columns: columns, spacing: AIRPGTheme.Spacing.s) {
            ForEach(Array(guesses.enumerated()), id: \.offset) { index, guess in
                GuessCard(guess: guess, small: false)
                    .accessibilityIdentifier("test.card.\(index)")
            }
        }
    }

    private var badRow: some View {
        VStack(spacing: AIRPGTheme.Spacing.s) {
            Text("Unvaried Pip (only saw red apples)")
                .font(AIRPGTheme.Typography.caption)
                .foregroundStyle(AIRPGTheme.Colors.textSecondary)
            HStack(spacing: AIRPGTheme.PixelScale.unit * 2) {
                ForEach(Array(badGuesses.enumerated()), id: \.offset) { index, guess in
                    GuessCard(guess: guess, small: true)
                        .accessibilityIdentifier("test.badCard.\(index)")
                }
            }
            Text("Unvaried Pip got \(Exam.score(badGuesses)) of 6 right")
                .font(AIRPGTheme.Typography.headline)
                .foregroundStyle(AIRPGTheme.Colors.textPrimary)
                .accessibilityIdentifier("test.badScore")
        }
        .padding(.top, AIRPGTheme.Spacing.s)
    }

    // MARK: Buttons

    @ViewBuilder private var actions: some View {
        if !revealed {
            Button { change { revealed = true } } label: {
                PixelText("Show new apples", pixelSize: AIRPGTheme.PixelScale.icon)
            }
            .buttonStyle(PixelButtonStyle())
            .accessibilityLabel("Show new apples")
            .accessibilityIdentifier("test.reveal")
        } else {
            HStack(spacing: AIRPGTheme.Spacing.m) {
                if !showBadData {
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
                Button { flow.advance() } label: {
                    PixelText("Next", pixelSize: AIRPGTheme.PixelScale.icon)
                }
                .buttonStyle(PixelButtonStyle())
                .frame(maxWidth: showBadData ? .infinity : 120)
                .accessibilityLabel("Next")
                .accessibilityIdentifier("test.next")
            }
        }
    }

    private func change(_ body: () -> Void) {
        if reduceMotion { body() } else { withAnimation(AIRPGTheme.Motion.snappy, body) }
    }
}

// MARK: - Guess card

/// One new apple: sprite (tint = redness, scale = size), Pip's answer in words, confidence, ✓/✗ by shape.
private struct GuessCard: View {
    let guess: PipGuess
    let small: Bool

    private var spriteScale: CGFloat {
        let size = guess.apple.size
        let bucket = size < 1.0 / 3.0 ? 0 : (size < 2.0 / 3.0 ? 1 : 2)
        return CGFloat(small ? [2, 2, 3][bucket] : [3, 4, 5][bucket])
    }

    var body: some View {
        let appleBox: CGFloat = small ? 48 : 60
        VStack(spacing: small ? AIRPGTheme.Spacing.xxs : AIRPGTheme.Spacing.xs) {
            PixelSpriteView(sprite: PixelArt.apple(redness: guess.apple.redness), pixelSize: spriteScale)
                .frame(height: appleBox, alignment: .bottom)
            Text(guess.saysRipe ? "Ripe" : "Not yet")
                .font(small ? AIRPGTheme.Typography.caption : AIRPGTheme.Typography.headline)
                .foregroundStyle(AIRPGTheme.Colors.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            HStack(spacing: AIRPGTheme.Spacing.xxs) {
                if !small {
                    Text("\(guess.confidencePercent)%")
                        .font(AIRPGTheme.Typography.number)
                        .foregroundStyle(AIRPGTheme.Colors.textSecondary)
                }
                PixelSpriteView(sprite: guess.isCorrect ? PixelArt.markYes : PixelArt.markNo,
                                pixelSize: small ? 2 : 3)
            }
            if small {
                Text("\(guess.confidencePercent)%")
                    .font(AIRPGTheme.Typography.caption)
                    .foregroundStyle(AIRPGTheme.Colors.textSecondary)
            }
        }
        .frame(maxWidth: .infinity)
        .pixelPanel(padding: small ? AIRPGTheme.Spacing.xxs : AIRPGTheme.Spacing.s)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(guess.apple.spokenDescription). Pip says \(guess.saysRipe ? "ripe" : "not yet"), \(guess.confidencePercent)% sure. \(guess.isCorrect ? "Correct" : "Wrong")")
    }
}

#Preview {
    TestView(flow: GameFlow(stage: .test))
}
