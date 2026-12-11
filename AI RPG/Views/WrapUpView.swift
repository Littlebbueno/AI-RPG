import SwiftUI

/// Wrap-up: what the player did, why data matters, the bridge to chatbots, a next-word guess, Play again.
struct WrapUpView: View {
    @Bindable var flow: GameFlow

    static let lines = [
        "You trained a real neural network! My brain has 17 numbers, and training nudged them until my guesses got good.",
        "Good, varied examples matter. A robot that never saw a green apple gets fooled.",
        "Chatbots use the same idea, with billions of numbers, trained on tons of text to guess the next word.",
        "Your turn! I read a few sentences. Which word comes next? Ripe apples are red and…",
        "The end. Thanks for teaching me!",
    ]
    static let wordLineIndex = 3
    static func answerLine(_ top: String) -> String {
        "\"\(top)\" came next most often in what I read. That's next-word guessing!"
    }

    static let wordGuesses = NextWordModel(sentences: NextWordModel.pipSentences).guesses(after: "and")

    @State private var lineIndex = 0
    @State private var picked: String?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var onWordLine: Bool { lineIndex == Self.wordLineIndex }
    private var isLastLine: Bool { lineIndex == Self.lines.count - 1 }

    private var dialogue: String {
        if onWordLine, picked != nil, let top = Self.wordGuesses.first { return Self.answerLine(top.word) }
        return Self.lines[lineIndex]
    }

    private var pipFace: PixelSprite {
        switch lineIndex {
        case 1: PixelArt.pipConfused
        case Self.wordLineIndex: picked == nil ? PixelArt.pipThinking : PixelArt.pipHappy
        default: PixelArt.pipHappy
        }
    }

    var body: some View {
        GeometryReader { proxy in
            let compact = proxy.size.height < 760
            VStack(spacing: 0) {
                SpeechHeader(face: pipFace, dialogue: dialogue,
                             pipIdentifier: "wrap.pip", dialogueIdentifier: "wrap.dialogue", compact: compact)

                VStack(spacing: AIRPGTheme.Spacing.m) {
                    Spacer(minLength: 0)
                    middle
                    Spacer(minLength: 0)
                    actions
                }
                .padding(.horizontal, AIRPGTheme.Spacing.screen)
                .padding(.vertical, AIRPGTheme.Spacing.m)
                .frame(maxWidth: AIRPGTheme.Layout.maxContentWidth)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                GroundStrip()
                    .frame(height: AIRPGTheme.PixelScale.unit * 4)
                    .ignoresSafeArea(edges: .bottom)
            }
        }
        .background(AIRPGTheme.Colors.background.ignoresSafeArea())
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("wrap.screen")
    }

    // MARK: Middle: picture for each line

    @ViewBuilder private var middle: some View {
        switch lineIndex {
        case 0:
            MiniNetworkDecoration()
                .frame(width: 216, height: 128)
        case 1:
            HStack(alignment: .bottom, spacing: AIRPGTheme.Spacing.l) {
                PixelSpriteView(sprite: PixelArt.appleRed, pixelSize: AIRPGTheme.PixelScale.sprite)
                PixelSpriteView(sprite: PixelArt.appleOrange, pixelSize: AIRPGTheme.PixelScale.sprite)
                PixelSpriteView(sprite: PixelArt.appleGreen, pixelSize: AIRPGTheme.PixelScale.sprite)
            }
            .accessibilityHidden(true)
        case 2:
            HStack(spacing: AIRPGTheme.Spacing.s) {
                ForEach(0..<5, id: \.self) { i in
                    PixelSpriteView(sprite: i.isMultiple(of: 2) ? PixelArt.neuronOn : PixelArt.neuronOff,
                                    pixelSize: AIRPGTheme.Network.neuronScale)
                }
            }
            .accessibilityHidden(true)
        case Self.wordLineIndex:
            wordChoices
        default:
            PixelSpriteView(sprite: PixelArt.heart, pixelSize: AIRPGTheme.PixelScale.large)
                .accessibilityHidden(true)
        }
    }

    private var wordChoices: some View {
        VStack(spacing: AIRPGTheme.Spacing.s) {
            ForEach(Self.wordGuesses, id: \.word) { guess in
                let percent = Int((guess.probability * 100).rounded())
                HStack(spacing: AIRPGTheme.Spacing.s) {
                    Button { pick(guess.word) } label: {
                        Text(guess.word)
                            .font(AIRPGTheme.Typography.headline)
                            .foregroundStyle(AIRPGTheme.Colors.textPrimary)
                    }
                    .buttonStyle(PixelButtonStyle(kind: picked == guess.word ? .primary : .secondary))
                    .frame(width: 120)
                    .accessibilityLabel(guess.word)
                    .accessibilityIdentifier("wrap.word.\(guess.word)")

                    WordBar(fraction: guess.probability, percent: percent)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(guess.word) came next")
                        .accessibilityValue("\(percent)%")
                        .accessibilityIdentifier("wrap.bar.\(guess.word)")
                }
            }
        }
    }

    // MARK: Buttons

    @ViewBuilder private var actions: some View {
        if isLastLine {
            Button { flow.restart() } label: {
                PixelText("Play again", pixelSize: AIRPGTheme.PixelScale.icon)
            }
            .buttonStyle(PixelButtonStyle())
            .accessibilityLabel("Play again")
            .accessibilityIdentifier("wrap.playAgain")
        } else if !onWordLine || picked != nil {
            Button(action: next) {
                PixelText("Next", pixelSize: AIRPGTheme.PixelScale.icon)
            }
            .buttonStyle(PixelButtonStyle())
            .accessibilityLabel("Next")
            .accessibilityIdentifier("wrap.next")
        }
    }

    private func next() {
        change { lineIndex = min(lineIndex + 1, Self.lines.count - 1) }
    }

    private func pick(_ word: String) {
        change { picked = word }
    }

    private func change(_ body: () -> Void) {
        if reduceMotion { body() } else { withAnimation(AIRPGTheme.Motion.snappy, body) }
    }
}

/// Horizontal pixel bar with the percent on the right.
private struct WordBar: View {
    let fraction: Double
    let percent: Int

    var body: some View {
        HStack(spacing: AIRPGTheme.Spacing.xs) {
            GeometryReader { proxy in
                let u = AIRPGTheme.PixelScale.unit
                let width = ((proxy.size.width * fraction) / u).rounded() * u
                ZStack(alignment: .leading) {
                    AIRPGTheme.Colors.oopsEmpty
                    AIRPGTheme.Colors.primary.frame(width: width)
                }
            }
            .frame(height: 24)
            .padding(AIRPGTheme.PixelScale.unit)
            .background(PixelPanelBackground(fill: AIRPGTheme.Colors.surface, shade: AIRPGTheme.Colors.surface))
            Text("\(percent)%")
                .font(AIRPGTheme.Typography.number)
                .foregroundStyle(AIRPGTheme.Colors.textPrimary)
                .frame(minWidth: 48, alignment: .trailing)
        }
    }
}

#Preview {
    WrapUpView(flow: GameFlow(stage: .wrapUp))
}
