import SwiftUI

/// Wrap-up: what the player did, why data matters, the bridge to chatbots, a next-word guess, Play again.
/// Visual reference: design/screens/06-wrap-*.png, design/README.md §9.
struct WrapUpView: View {
    @Bindable var flow: GameFlow

    static let lines = [
        "You trained a real neural network! Wally's brain has 21 numbers, and training nudged them until his guesses got good.",
        "Good, varied examples matter. A robot that never saw a tomato with holes gets fooled.",
        "Chatbots use the same idea, with billions of numbers, trained on tons of text to guess the next word.",
        "Your turn! I read a few sentences. Which word comes next? Good tomatoes are red and…",
        "The end. Thanks for teaching me!",
    ]
    /// Who says each line (parallel to `lines`).
    static let speakers: [Speaker] = [.gohan, .gohan, .gohan, .wally, .wally]
    static let answerSpeaker: Speaker = .wally
    static let wordLineIndex = 3
    static func answerLine(_ top: String) -> String {
        "\"\(top)\" came next most often in what I read. That's next-word guessing!"
    }

    static let wordGuesses = NextWordModel(sentences: NextWordModel.wallySentences).guesses(after: "and")

    @State private var lineIndex = 0
    @State private var picked: String?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var onWordLine: Bool { lineIndex == Self.wordLineIndex }
    private var isLastLine: Bool { lineIndex == Self.lines.count - 1 }

    private var dialogue: String {
        if onWordLine, picked != nil, let top = Self.wordGuesses.first { return Self.answerLine(top.word) }
        return Self.lines[lineIndex]
    }

    private var speaker: Speaker {
        if onWordLine, picked != nil { return Self.answerSpeaker }
        return Self.speakers[lineIndex]
    }

    private var gohanFace: PixelSprite {
        switch lineIndex {
        case 0: PixelArt.gohanPortraitHappy
        case 1: PixelArt.gohanPortraitTalk
        default: PixelArt.gohanPortraitThinking
        }
    }

    private var wallyFace: PixelSprite {
        switch lineIndex {
        case 0: PixelArt.wallyHappy
        case 1: PixelArt.wallyConfused
        case 2: PixelArt.wallyThinking
        case Self.wordLineIndex: picked == nil ? PixelArt.wallyThinking : PixelArt.wallyHappy
        default: PixelArt.wallyHappy
        }
    }

    var body: some View {
        GeometryReader { proxy in
            let roomy = proxy.size.height >= 800
            VStack(spacing: 0) {
                // The sky takes up to its full height first; the cream area keeps at least its content.
                sky
                    .frame(maxWidth: .infinity, minHeight: 96, maxHeight: roomy ? 300 : 220)
                    .background(AIRPGTheme.Colors.skyMiddle.ignoresSafeArea(edges: .top))
                    .layoutPriority(1)
                DitherRow(top: AIRPGTheme.Colors.skyMiddle, bottom: AIRPGTheme.Colors.grass)
                GroundStrip().frame(height: AIRPGTheme.PixelScale.unit * 3).clipped()

                VStack(spacing: AIRPGTheme.Spacing.m) {
                    middle
                        .frame(maxHeight: .infinity, alignment: .top)
                    actions
                }
                .padding(.horizontal, AIRPGTheme.Spacing.screen)
                .padding(.top, AIRPGTheme.Spacing.m)
                .padding(.bottom, DialogueLayout.buttonGap)
                .frame(maxWidth: AIRPGTheme.Layout.maxContentWidth)
                .frame(maxWidth: .infinity)

                DialogueBar(speaker: speaker, face: wallyFace, gohanFace: gohanFace, dialogue: dialogue,
                            wallyIdentifier: "wrap.wally", gohanIdentifier: "wrap.gohan",
                            speakerIdentifier: "wrap.speaker", dialogueIdentifier: "wrap.dialogue",
                            wallyScale: DialogueLayout.wallyScale(proxy.size))
            }
        }
        .background(AIRPGTheme.Colors.background.ignoresSafeArea())
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("wrap.screen")
    }

    // MARK: Sky: stars (hearts on the last line), the brain on line 1, basket + crate props on the grass

    private var sky: some View {
        ZStack(alignment: .bottom) {
            GeometryReader { box in
                let sprite = isLastLine ? PixelArt.heart : PixelArt.star
                let spots: [(CGFloat, CGFloat)] = [(0.08, 0.14), (0.9, 0.2), (0.07, 0.5), (0.93, 0.56)]
                ZStack(alignment: .topLeading) {
                    ForEach(0..<spots.count, id: \.self) { i in
                        PixelSpriteView(sprite: sprite, pixelSize: AIRPGTheme.PixelScale.sprite)
                            .position(x: (box.size.width * spots[i].0 / 4).rounded() * 4,
                                      y: (box.size.height * spots[i].1 / 4).rounded() * 4)
                    }
                }
            }
            .accessibilityHidden(true)

            HStack(alignment: .bottom) {
                Prop(container: PixelArt.basket, redness: 0.95)
                Spacer(minLength: 0)
                Prop(container: PixelArt.crate, redness: 0.1)
            }
            .padding(.horizontal, AIRPGTheme.Spacing.m)
            .accessibilityHidden(true)

            if lineIndex == 0 {
                WrapBrain(network: flow.brain)
                    .frame(maxWidth: 180, maxHeight: 136)
                    .padding(AIRPGTheme.Spacing.m)
                    .background(PixelPanelBackground(fill: AIRPGTheme.Colors.brainBackground,
                                                     shade: AIRPGTheme.Colors.brainBackground))
                    .padding(.vertical, AIRPGTheme.Spacing.m)
                    .frame(maxHeight: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Wally's brain: 3 inputs, 4 hidden neurons, 1 output, 21 numbers: 16 weights + 5 biases")
                    .accessibilityIdentifier("wrap.brain")
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: AIRPGTheme.Layout.maxContentWidth)
    }

    // MARK: Cream area: caption or word choices for the line

    @ViewBuilder private var middle: some View {
        switch lineIndex {
        case 0:
            Text("21 numbers: 16 weights + 5 biases")
                .font(AIRPGTheme.Typography.caption)
                .foregroundStyle(AIRPGTheme.Colors.textSecondary)
                .accessibilityHidden(true)
        case Self.wordLineIndex:
            wordChoices
        default:
            Color.clear.frame(height: 0)
        }
    }

    private var wordChoices: some View {
        VStack(spacing: AIRPGTheme.PixelScale.unit * 2) {
            ForEach(Self.wordGuesses, id: \.word) { guess in
                let percent = Int((guess.probability * 100).rounded())
                let isTop = guess.word == Self.wordGuesses.first?.word
                Button { pick(guess.word) } label: {
                    HStack(spacing: AIRPGTheme.Spacing.xs) {
                        PixelText(guess.word, pixelSize: AIRPGTheme.PixelScale.sprite)
                        if isTop && picked != nil {
                            PixelSpriteView(sprite: PixelArt.star, pixelSize: AIRPGTheme.PixelScale.sprite)
                                .accessibilityHidden(true)
                        }
                        Spacer(minLength: 0)
                    }
                }
                .buttonStyle(WordButtonStyle(selected: picked == guess.word))
                .accessibilityLabel(guess.word)
                .accessibilityIdentifier("wrap.word.\(guess.word)")
                .overlay(alignment: .trailing) {
                    WordBar(fraction: guess.probability, percent: percent)
                        .frame(width: 180)
                        .padding(.trailing, AIRPGTheme.Spacing.m)
                        .padding(.bottom, AIRPGTheme.Shape.depth)
                        .allowsHitTesting(false)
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
            .frame(width: AIRPGTheme.PixelScale.unit * 71)
            .accessibilityLabel("Play again")
            .accessibilityIdentifier("wrap.playAgain")
        } else if !onWordLine || picked != nil {
            Button(action: next) {
                PixelText("Next", pixelSize: AIRPGTheme.PixelScale.icon)
            }
            .buttonStyle(PixelButtonStyle())
            .frame(width: AIRPGTheme.PixelScale.unit * 45)
            .accessibilityLabel("Next")
            .accessibilityIdentifier("wrap.next")
        } else {
            // Keeps the layout steady before a word is picked.
            Color.clear.frame(height: AIRPGTheme.Layout.buttonHeight)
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

// MARK: - Parts

/// Basket or crate standing on the sky's grass line with one tomato on top.
private struct Prop: View {
    let container: PixelSprite
    let redness: Double

    var body: some View {
        VStack(spacing: -AIRPGTheme.PixelScale.unit * 2) {
            PixelSpriteView(sprite: PixelArt.tomato(redness: redness), pixelSize: AIRPGTheme.PixelScale.icon)
            PixelSpriteView(sprite: container, pixelSize: AIRPGTheme.PixelScale.icon)
        }
    }
}

/// Full-width paper button for a word; tealLight/teal once picked.
private struct WordButtonStyle: ButtonStyle {
    let selected: Bool

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let fill = selected ? AIRPGTheme.Colors.primaryHighlight : AIRPGTheme.Colors.surface
        let shade = selected ? AIRPGTheme.Colors.primary : AIRPGTheme.Colors.surfaceShade
        return configuration.label
            .frame(maxWidth: .infinity, minHeight: 60 - AIRPGTheme.Shape.depth)
            .padding(.horizontal, AIRPGTheme.Spacing.m)
            .padding(.bottom, AIRPGTheme.Shape.depth)
            .background(PixelPanelBackground(fill: pressed ? shade : fill, shade: shade))
            .contentShape(Rectangle())
    }
}

/// Ink-framed bar: sand track, glow fill with a glowLight top line, percent on the right.
private struct WordBar: View {
    let fraction: Double
    let percent: Int

    var body: some View {
        let u = AIRPGTheme.PixelScale.unit
        HStack(spacing: AIRPGTheme.Spacing.s) {
            GeometryReader { proxy in
                let width = ((proxy.size.width * fraction) / u).rounded() * u
                ZStack(alignment: .leading) {
                    AIRPGTheme.Colors.surfaceShade
                    VStack(spacing: 0) {
                        AIRPGTheme.Palette.glowLight.frame(height: u)
                        AIRPGTheme.Palette.glow
                    }
                    .frame(width: width)
                }
            }
            .padding(u)
            .background(AIRPGTheme.Colors.outline)
            .frame(height: u * 7)
            Text("\(percent)%")
                .font(AIRPGTheme.Typography.number)
                .foregroundStyle(AIRPGTheme.Colors.textPrimary)
                .frame(width: 48, alignment: .trailing)
        }
    }
}

/// Wally's real 3-4-1 brain on cream: solid teal for positive weights, dashed coral for negative, stone when weak.
private struct WrapBrain: View {
    let network: NeuralNetwork
    private let sample: [Double] = [0.9, 0.85, 0]

    /// Largest neuron scale (4 / 3 / 2) that keeps at least 8 pt between the hidden neurons.
    private func scale(forPitch pitch: CGFloat) -> CGFloat {
        for s in [AIRPGTheme.Network.neuronScale, 3] where pitch >= 8 * s + 8 { return s }
        return 2
    }

    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width, h = proxy.size.height
            let scale = scale(forPitch: 0.8 * h / CGFloat(max(network.hiddenWeights.count - 1, 1)))
            let snap = { (v: CGFloat) in (v / AIRPGTheme.PixelScale.unit).rounded() * AIRPGTheme.PixelScale.unit }
            let hiddenCount = network.hiddenWeights.count
            let inputs = [0.2, 0.5, 0.8].map { CGPoint(x: snap(w * 0.1), y: snap(h * $0)) }
            let hidden = (0..<hiddenCount).map {
                CGPoint(x: snap(w * 0.5), y: snap(h * (0.1 + 0.8 * CGFloat($0) / CGFloat(max(hiddenCount - 1, 1)))))
            }
            let output = CGPoint(x: snap(w * 0.9), y: snap(h * 0.5))
            let activations = network.hiddenActivations(for: sample)
            let ripe = network.predict(sample)[0]
            ZStack(alignment: .topLeading) {
                Canvas(rendersAsynchronously: false) { context, _ in
                    for (j, row) in network.hiddenWeights.enumerated() {
                        for (i, weight) in row.enumerated() { line(context, inputs[i], hidden[j], weight) }
                    }
                    for (j, weight) in (network.outputWeights.first ?? []).enumerated() {
                        line(context, hidden[j], output, weight)
                    }
                }
                ForEach(0..<inputs.count, id: \.self) { i in neuron(on: true, scale: scale).position(inputs[i]) }
                ForEach(0..<hiddenCount, id: \.self) { j in neuron(on: activations[j] >= 0.35, scale: scale).position(hidden[j]) }
                neuron(on: ripe >= 0.35, scale: scale).position(output)
            }
        }
        .accessibilityLabel("Wally's brain: 3 inputs, 4 hidden neurons, 1 output")
    }

    private func line(_ context: GraphicsContext, _ a: CGPoint, _ b: CGPoint, _ weight: Double) {
        let step = BrainVisual.thickness(forWeight: weight)
        let positive = BrainVisual.isPositive(weight)
        let color: Color = step == 1 ? AIRPGTheme.Colors.weightWeak
            : (positive ? AIRPGTheme.Colors.weightPositive : AIRPGTheme.Colors.weightNegative)
        var path = Path()
        path.move(to: a)
        path.addLine(to: b)
        context.stroke(path, with: .color(color),
                       style: StrokeStyle(lineWidth: AIRPGTheme.Network.lineWidth(forThickness: step), lineCap: .butt,
                                          dash: positive ? [] : AIRPGTheme.Network.negativeDash))
    }

    private func neuron(on: Bool, scale: CGFloat) -> some View {
        PixelSpriteView(sprite: on ? PixelArt.neuronOn : PixelArt.neuronOff, pixelSize: scale)
    }
}

#Preview {
    WrapUpView(flow: GameFlow(stage: .wrapUp))
}
