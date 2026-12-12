import SwiftUI

/// Train scene: each press of Train runs a round of real gradient descent and the player watches
/// the connections change, the oops meter drop and Wally's guesses come to agree with the examples.
struct TrainView: View {
    @Bindable var flow: GameFlow

    static let startLine = "Press Train and watch Wally's brain learn!"
    static let startSpeaker: Speaker = .gohan
    static let runningSpeaker: Speaker = .wally
    static let agreeSpeaker: Speaker = .wally
    static let runningLine = "Thinking… nudging my connections!"
    static let agreeLine = "I agree with all your examples now!"
    static let mixedLine = "I still mix some up. Train me again?"

    @State private var running = false
    @State private var selected = 0
    /// Help lines being explained in the bubble (intro or a "?" replay); nil when no help shows.
    @State private var helpSteps: [HelpStep]?
    @State private var helpIndex = 0
    @State private var helpIsIntro = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var session: TrainingSession? { flow.training }
    private var stepCount: Int { session?.stepCount ?? 0 }
    private var accuracy: Double { session?.accuracy ?? 0 }

    private var helping: Bool { helpSteps != nil }

    /// The help line on screen, if a help sequence is running.
    private var helpStep: HelpStep? {
        guard let helpSteps, helpSteps.indices.contains(helpIndex) else { return nil }
        return helpSteps[helpIndex]
    }

    /// Part of the brain diagram to highlight while a brain line shows (spec 008).
    private var currentFocus: BrainPart? {
        guard let helpStep else { return nil }
        return TrainHelp.focus(for: helpStep.topic, line: helpStep.line)
    }

    private var dialogue: String {
        if let helpStep { return helpStep.text }
        if running { return Self.runningLine }
        if stepCount == 0 { return Self.startLine }
        return accuracy == 1 ? Self.agreeLine : Self.mixedLine
    }

    /// Gohan opens the scene; from there on Wally talks (help lines, thinking, agreeing, still mixing up).
    private var speaker: Speaker {
        if helpStep != nil { return .wally }
        if running { return Self.runningSpeaker }
        if stepCount == 0 { return Self.startSpeaker }
        return Self.agreeSpeaker
    }

    private var wallyFace: PixelSprite {
        if let helpStep { return helpStep.line == 0 ? PixelArt.wallyHappy : PixelArt.wally }
        if running { return PixelArt.wallyThinking }
        return accuracy == 1 ? PixelArt.wallyHappy : PixelArt.wally
    }

    var body: some View {
        GeometryReader { proxy in
            let compact = proxy.size.height < 760
            // Short phones (under 900 pt) also need room for the dialogue bar below the content.
            let tight = proxy.size.height < 900
            let contentWidth = min(proxy.size.width, AIRPGTheme.Layout.maxContentWidth) - AIRPGTheme.Spacing.screen * 2
            VStack(spacing: 0) {
                TopSkyBand()

                VStack(spacing: compact || tight ? AIRPGTheme.Spacing.s : AIRPGTheme.Spacing.m) {
                    if let session {
                        brainPanel(session: session, minHeight: tight ? 100 : 150)
                            .frame(maxHeight: .infinity)
                            // While Wally explains the Oops meter, the brain steps back (design §11; brain tour unchanged).
                            .opacity(helpStep?.topic == .oops ? 0.3 : 1)
                        tomatoRow(session: session, width: contentWidth, compact: compact || tight)
                        oopsPanel(session: session, compact: compact || tight)
                    }
                    actions
                }
                .padding(.horizontal, AIRPGTheme.Spacing.screen)
                .padding(.top, compact ? AIRPGTheme.Spacing.s : AIRPGTheme.Spacing.m)
                .padding(.bottom, DialogueLayout.buttonGap)
                .frame(maxWidth: AIRPGTheme.Layout.maxContentWidth)
                .frame(maxWidth: .infinity)

                DialogueBar(speaker: speaker, face: wallyFace, dialogue: dialogue,
                            wallyIdentifier: "train.wally", gohanIdentifier: "train.gohan",
                            speakerIdentifier: "train.speaker", dialogueIdentifier: "train.dialogue",
                            wallyScale: DialogueLayout.wallyScale(proxy.size),
                            onTap: { advanceHelp() }) {
                    if helping { DialogueNextButton(identifier: "train.dialogueNext", action: advanceHelp) }
                }
            }
        }
        .background(AIRPGTheme.Colors.background.ignoresSafeArea())
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("train.screen")
        .onAppear {
            if flow.training == nil { flow.beginTraining() }
            if !flow.hasSeenTrainIntro {
                beginHelp(TrainHelp.introTopics, intro: true)
            }
        }
    }

    // MARK: Brain panel: network, legend and the "?" key

    private func brainPanel(session: TrainingSession, minHeight: CGFloat) -> some View {
        VStack(spacing: AIRPGTheme.Spacing.xs) {
            BrainPanel(network: session.network,
                       input: session.examples.indices.contains(selected)
                           ? session.examples[selected].input : [0, 0, 0],
                       focus: currentFocus,
                       minHeight: minHeight)
            HStack(spacing: 0) {
                BrainLegend()
                Spacer(minLength: 0)
            }
        }
        // The "?" key floats over the brain's empty bottom-right corner, so the legend row stays one
        // line tall and the panel needs no extra height for it.
        .overlay(alignment: .bottomTrailing) {
            helpKey(label: "What is Wally's brain?", identifier: "train.brainHelp",
                    enabled: !running && !helping) {
                beginHelp([.brain], intro: false)
            }
        }
        .padding(AIRPGTheme.Spacing.s)
        .background(PixelPanelBackground(fill: AIRPGTheme.Colors.brainBackground,
                                         shade: AIRPGTheme.Colors.brainBackground))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Wally's brain: 3 inputs, 4 hidden neurons, 1 output")
        .accessibilityIdentifier("train.brain")
    }

    // MARK: Tomato row

    private func tomatoRow(session: TrainingSession, width: CGFloat, compact: Bool) -> some View {
        let count = session.examples.count
        let gap = AIRPGTheme.PixelScale.unit * 2
        let fit = (width - gap * CGFloat(max(count - 1, 0))) / CGFloat(max(count, 1))
        let cardWidth = min(56, max(44, (fit / AIRPGTheme.PixelScale.unit).rounded(.down) * AIRPGTheme.PixelScale.unit))
        let agreements = session.agreements
        let labelled = flow.teaching.labelled
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: gap) {
                ForEach(0..<count, id: \.self) { index in
                    let taughtRipe = session.examples[index].target[0] >= 0.5
                    let description = index < labelled.count ? labelled[index].tomato.spokenDescription : "Tomato"
                    let redness = session.examples[index].input[0]
                    let holes = session.examples[index].input[2]
                    ExampleCard(redness: redness, holes: holes, agrees: agreements[index], selected: index == selected,
                                width: cardWidth, compact: compact) {
                        selected = index
                    }
                    .accessibilityLabel("\(description), taught \(taughtRipe ? "good" : "bad"), Wally \(agreements[index] ? "agrees" : "disagrees")")
                    .accessibilityAddTraits(index == selected ? .isSelected : [])
                    .accessibilityIdentifier("train.example.\(index)")
                }
            }
            .padding(.top, AIRPGTheme.PixelScale.unit)
            .frame(minWidth: width)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    // MARK: Oops panel: meter, "?", caption, steps and the chart

    private func oopsPanel(session: TrainingSession, compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: AIRPGTheme.Spacing.xs) {
            HStack(spacing: AIRPGTheme.Spacing.s) {
                OopsMeter(value: Double(session.oopsPercent) / 100, segments: 8)
                    .accessibilityLabel("Oops meter")
                    .accessibilityValue("\(session.oopsPercent)%")
                    .accessibilityHint("How wrong Wally's guesses are")
                    .accessibilityIdentifier("train.oops")
                helpKey(label: "What is the Oops meter?", identifier: "train.oopsHelp", enabled: !running && !helping) {
                    beginHelp([.oops], intro: false)
                }
            }
            HStack {
                Text("Oops = how wrong Wally is")
                    .font(AIRPGTheme.Typography.caption)
                    .foregroundStyle(AIRPGTheme.Colors.textSecondary)
                    .accessibilityIdentifier("train.oopsCaption")
                Spacer()
                Text("Steps: \(session.stepCount)")
                    .font(AIRPGTheme.Typography.caption)
                    .foregroundStyle(AIRPGTheme.Colors.textPrimary)
                    .accessibilityIdentifier("train.steps")
            }
            OopsChart(history: session.lossHistory, compact: compact)
        }
        .pixelPanel(padding: AIRPGTheme.Spacing.s)
        .accessibilityElement(children: .contain)
        // The four glow brackets mark the panel Wally is talking about during Oops help.
        .overlay {
            if helpStep?.topic == .oops {
                GeometryReader { proxy in
                    Brackets(rect: CGRect(origin: .zero, size: proxy.size)
                        .insetBy(dx: AIRPGTheme.PixelScale.unit, dy: AIRPGTheme.PixelScale.unit))
                }
            }
        }
    }

    /// 44 pt pixel "?" key. Disabled keys use the same lavender look as the disabled buttons.
    private func helpKey(label: String, identifier: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            PixelText("?", pixelSize: AIRPGTheme.PixelScale.icon)
                .frame(width: AIRPGTheme.Layout.minTap, height: AIRPGTheme.Layout.minTap)
                .background(enabled
                    ? PixelPanelBackground(fill: AIRPGTheme.Colors.surface, shade: AIRPGTheme.Colors.surfaceShade)
                    : PixelPanelBackground(fill: AIRPGTheme.Colors.disabled, shade: AIRPGTheme.Colors.disabled,
                                           border: AIRPGTheme.Colors.disabledText))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel(label)
        .accessibilityIdentifier(identifier)
    }

    // MARK: Help sequences (bubble)

    /// One line of a help sequence, with the topic it belongs to (for the brain highlight).
    private struct HelpStep {
        let topic: HelpTopic
        let line: Int
        let text: String
    }

    private func beginHelp(_ topics: [HelpTopic], intro: Bool) {
        helpSteps = topics.flatMap { topic in
            TrainHelp.lines(for: topic).enumerated().map { HelpStep(topic: topic, line: $0.offset, text: $0.element) }
        }
        helpIndex = 0
        helpIsIntro = intro
    }

    private func advanceHelp() {
        guard let helpSteps else { return }
        if helpIndex + 1 < helpSteps.count {
            change { helpIndex += 1 }
            return
        }
        change { self.helpSteps = nil }
        if helpIsIntro { flow.markTrainIntroSeen() }
    }

    private func change(_ body: () -> Void) {
        if reduceMotion { body() } else { withAnimation(AIRPGTheme.Motion.snappy, body) }
    }

    // MARK: Buttons

    private var actions: some View {
        HStack(spacing: AIRPGTheme.Spacing.m) {
            Button(action: train) {
                PixelText("Train", pixelSize: AIRPGTheme.PixelScale.icon)
            }
            .buttonStyle(PixelButtonStyle())
            .disabled(running || session == nil || helping)
            .accessibilityLabel("Train")
            .accessibilityIdentifier("train.train")

            Button { flow.advance() } label: {
                PixelText("Test Wally", pixelSize: AIRPGTheme.PixelScale.icon)
            }
            .buttonStyle(PixelButtonStyle(kind: .secondary))
            .disabled(running || stepCount == 0 || helping)
            .accessibilityLabel("Test Wally")
            .accessibilityIdentifier("train.test")
        }
    }

    /// One round: ticks every ~100 ms so the brain visibly changes; at once with Reduce Motion.
    private func train() {
        guard !running, flow.training != nil else { return }
        if reduceMotion {
            flow.trainRound()
            return
        }
        running = true
        Task { @MainActor in
            for _ in 0..<TrainingSession.ticksPerRound {
                try? await Task.sleep(for: .milliseconds(100))
                guard var next = flow.training else { break }
                next.tick()
                flow.setTraining(next)
            }
            running = false
        }
    }
}

// MARK: - Brain panel

/// The 3-4-1 network on a dark panel: line thickness/style from each weight, neurons lit by the selected tomato.
/// Column labels sit above the network; while a brain line shows, the focused part stays lit and the rest dims.
private struct BrainPanel: View {
    let network: NeuralNetwork
    let input: [Double]
    let focus: BrainPart?
    let minHeight: CGFloat

    /// Neuron art scale for a panel of this height: the largest of 4 / 3 / 2 that keeps at least 8 pt
    /// between the four hidden neurons (pitch = body + 8 pt) with the halos clear of the column labels.
    private static func scale(forHeight h: CGFloat) -> CGFloat {
        for s in [AIRPGTheme.Network.neuronScale, 3, 2] where h >= 38 + 34 * s { return s }
        return 2
    }

    private let dimmed: Double = 0.3
    private let labelY: CGFloat = 8

    var body: some View {
        GeometryReader { proxy in
            let neuronScale = Self.scale(forHeight: proxy.size.height)
            let neuronSize = neuronScale * 8
            let layout = Layout(size: proxy.size, hidden: network.hiddenWeights.count, neuronScale: neuronScale)
            let hidden = network.hiddenActivations(for: input)
            let output = network.predict(input)
            ZStack(alignment: .topLeading) {
                Canvas(rendersAsynchronously: false) { context, _ in
                    for (j, row) in network.hiddenWeights.enumerated() {
                        for (i, w) in row.enumerated() {
                            drawConnection(context, from: layout.inputs[i], to: layout.hidden[j], weight: w)
                        }
                    }
                    for (k, row) in network.outputWeights.enumerated() {
                        for (j, w) in row.enumerated() {
                            drawConnection(context, from: layout.hidden[j], to: layout.outputs[k], weight: w)
                        }
                    }
                }
                .opacity(focus == nil || focus == .connections ? 1 : dimmed)

                ForEach(0..<layout.inputs.count, id: \.self) { i in
                    neuron(activation: input[i], scale: neuronScale)
                        .position(layout.inputs[i])
                        .opacity(opacity(for: .inputs))
                }
                ForEach(0..<layout.hidden.count, id: \.self) { j in
                    neuron(activation: hidden[j], scale: neuronScale)
                        .position(layout.hidden[j])
                        .opacity(opacity(for: .hidden))
                }
                neuron(activation: output[0], scale: neuronScale)
                    .position(layout.outputs[0])
                    .opacity(opacity(for: .output))

                ForEach(Array(["red", "size", "holes"].enumerated()), id: \.offset) { i, name in
                    // Right edge sits just outside the halo; the holes icon goes left of its word.
                    HStack(spacing: 4) {
                        if name == "holes" {
                            PixelSpriteView(sprite: PixelArt.holesIcon, pixelSize: 2)
                        }
                        label(name, part: .inputs)
                    }
                    .frame(width: 90, alignment: .trailing)
                    .accessibilityIdentifier("train.brainInput.\(name)")
                    .position(x: layout.inputs[i].x - neuronScale * 6 - 2 - 45, y: layout.inputs[i].y)
                }
                label("good?", part: .output)
                    .position(x: layout.outputs[0].x + neuronSize + 8, y: layout.outputs[0].y)

                columnLabel("What Wally sees", part: .inputs, identifier: "train.brainLabel.inputs")
                    .position(x: layout.inputs[0].x, y: labelY)
                columnLabel("Thinking", part: .hidden, identifier: "train.brainLabel.hidden")
                    .position(x: layout.hidden[0].x, y: labelY)
                columnLabel("Answer", part: .output, identifier: "train.brainLabel.output")
                    .position(x: layout.outputs[0].x, y: labelY)

                if let focus, let rect = focusRect(focus, layout: layout, size: proxy.size) {
                    Brackets(rect: rect)
                }
            }
        }
        .frame(minHeight: minHeight)
    }

    // MARK: Focus

    /// Neurons of a layer are full strength unless another part is in focus.
    /// On the connections tour every neuron dims so the lines stand out.
    private func opacity(for part: BrainPart) -> Double {
        focus == nil || focus == part ? 1 : dimmed
    }

    /// Labels: cream normally, stone when another part is in focus, ink on a glow pill when focused.
    private func labelColor(_ part: BrainPart) -> Color {
        guard let focus else { return AIRPGTheme.Colors.brainLabel }
        return focus == part ? AIRPGTheme.Palette.ink : AIRPGTheme.Palette.stone
    }

    /// The bracket frame for a focused part, in this panel's coordinates.
    private func focusRect(_ part: BrainPart, layout: Layout, size: CGSize) -> CGRect? {
        let half: CGFloat = 46
        let panel = CGRect(origin: .zero, size: size)
        func column(_ x: CGFloat) -> CGRect {
            CGRect(x: x - half, y: 0, width: half * 2, height: size.height).intersection(panel)
        }
        switch part {
        case .inputs: return column(layout.inputs[0].x)
        case .hidden: return column(layout.hidden[0].x)
        case .output: return column(layout.outputs[0].x)
        case .connections: return panel
        }
    }

    // MARK: Layout

    private struct Layout {
        let inputs: [CGPoint]
        let hidden: [CGPoint]
        let outputs: [CGPoint]

        init(size: CGSize, hidden count: Int, neuronScale s: CGFloat) {
            func snap(_ v: CGFloat) -> CGFloat { v.rounded() }
            let w = size.width, h = size.height
            let xIn = snap(w * 0.26), xHidden = snap(w * 0.52), xOut = snap(w * 0.78)
            // The network sits below the column labels and above the bottom edge, with the neuron
            // halos (6 art px) clear of both. The three inputs span the same height as the hidden column.
            let top = 14 + 6 * s, bottom = h - 4 * s
            func y(_ i: Int, of n: Int) -> CGFloat {
                snap(top + (bottom - top) * CGFloat(i) / CGFloat(max(n - 1, 1)))
            }
            inputs = (0..<3).map { CGPoint(x: xIn, y: y($0, of: 3)) }
            hidden = (0..<count).map { CGPoint(x: xHidden, y: y($0, of: count)) }
            outputs = [CGPoint(x: xOut, y: snap((top + bottom) / 2))]
        }
    }

    private func drawConnection(_ context: GraphicsContext, from a: CGPoint, to b: CGPoint, weight: Double) {
        let step = BrainVisual.thickness(forWeight: weight)
        let positive = BrainVisual.isPositive(weight)
        let color: Color = step == 1 ? AIRPGTheme.Colors.weightWeak
            : (positive ? AIRPGTheme.Colors.weightPositiveOnDark : AIRPGTheme.Colors.weightNegative)
        var path = Path()
        path.move(to: a)
        path.addLine(to: b)
        let style = StrokeStyle(lineWidth: AIRPGTheme.Network.lineWidth(forThickness: step),
                                lineCap: .butt,
                                dash: positive ? [] : AIRPGTheme.Network.negativeDash)
        context.stroke(path, with: .color(color), style: style)
    }

    private func neuron(activation: Double, scale: CGFloat) -> some View {
        PixelSpriteView(sprite: activation >= 0.35 ? PixelArt.neuronOn : PixelArt.neuronOff, pixelSize: scale)
            .padding(scale * 2)
            .overlay { if activation >= 0.5 { Halo(unit: scale) } }
    }

    private func label(_ text: String, part: BrainPart) -> some View {
        Text(text)
            .font(AIRPGTheme.Typography.caption)
            .foregroundStyle(labelColor(part))
            .fixedSize()
    }

    private func columnLabel(_ text: String, part: BrainPart, identifier: String) -> some View {
        Text(text)
            .font(AIRPGTheme.Typography.caption)
            .foregroundStyle(labelColor(part))
            .padding(.horizontal, AIRPGTheme.Spacing.xxs)
            .background(focus == part ? AIRPGTheme.Palette.glow : Color.clear)
            .fixedSize()
            .accessibilityLabel(text)
            .accessibilityIdentifier(identifier)
    }
}

/// Four pixel corner brackets around the focused part of the brain diagram.
private struct Brackets: View {
    let rect: CGRect

    var body: some View {
        Canvas(rendersAsynchronously: false) { context, _ in
            let u = AIRPGTheme.PixelScale.unit
            let arm = u * 3
            let color = AIRPGTheme.Palette.glow
            let corners: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
                (rect.minX, rect.minY, 1, 1), (rect.maxX, rect.minY, -1, 1),
                (rect.minX, rect.maxY, 1, -1), (rect.maxX, rect.maxY, -1, -1),
            ]
            for (px, py, sx, sy) in corners {
                let hx = sx > 0 ? px : px - arm
                let hy = sy > 0 ? py : py - u
                context.fill(Path(CGRect(x: hx, y: hy, width: arm, height: u)), with: .color(color))
                let vx = sx > 0 ? px : px - u
                let vy = sy > 0 ? py : py - arm
                context.fill(Path(CGRect(x: vx, y: vy, width: u, height: arm)), with: .color(color))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Legend under the network: solid = toward good, dashed = toward bad, thin vs thick = strength.
private struct BrainLegend: View {
    var body: some View {
        HStack(spacing: AIRPGTheme.Spacing.xs) {
            item(solid: true) { Text("good") }
            item(solid: false) { Text("bad") }
            HStack(spacing: AIRPGTheme.Spacing.xxs) {
                strengthSample
                Text("stronger")
            }
        }
        .font(AIRPGTheme.Typography.caption)
        .foregroundStyle(AIRPGTheme.Colors.brainLabel)
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Solid line pushes toward good. Dashed line pushes toward bad. Thicker line is stronger.")
        .accessibilityIdentifier("train.brainLegend")
    }

    private func item<Label: View>(solid: Bool, @ViewBuilder label: () -> Label) -> some View {
        HStack(spacing: AIRPGTheme.Spacing.xxs) {
            Canvas(rendersAsynchronously: false) { context, size in
                var path = Path()
                path.move(to: CGPoint(x: 0, y: size.height / 2))
                path.addLine(to: CGPoint(x: size.width, y: size.height / 2))
                let style = solid
                    ? StrokeStyle(lineWidth: 4, lineCap: .butt)
                    : StrokeStyle(lineWidth: 4, lineCap: .butt, dash: AIRPGTheme.Network.negativeDash)
                context.stroke(path, with: .color(solid ? AIRPGTheme.Colors.weightPositiveOnDark : AIRPGTheme.Colors.weightNegative), style: style)
            }
            .frame(width: 24, height: 12)
            label()
        }
    }

    /// A thin grey stroke above a thick teal one.
    private var strengthSample: some View {
        Canvas(rendersAsynchronously: false) { context, size in
            var thin = Path()
            thin.move(to: CGPoint(x: 0, y: 3))
            thin.addLine(to: CGPoint(x: size.width, y: 3))
            context.stroke(thin, with: .color(AIRPGTheme.Colors.weightWeak), style: StrokeStyle(lineWidth: 2))
            var thick = Path()
            thick.move(to: CGPoint(x: 0, y: 9))
            thick.addLine(to: CGPoint(x: size.width, y: 9))
            context.stroke(thick, with: .color(AIRPGTheme.Colors.weightPositiveOnDark), style: StrokeStyle(lineWidth: 6))
        }
        .frame(width: 24, height: 12)
    }
}

/// 1 art px glow ticks around a lit neuron (top, bottom, left, right pairs).
private struct Halo: View {
    let unit: CGFloat
    var body: some View {
        Canvas(rendersAsynchronously: false) { context, size in
            let c = 12 * unit // canvas is 12 art px square (8 px neuron + 2 px margin each side)
            let s = size.width / c * unit
            let ticks: [(CGFloat, CGFloat)] = [(4, 0), (7, 0), (4, 11), (7, 11), (0, 4), (0, 7), (11, 4), (11, 7)]
            for (x, y) in ticks {
                context.fill(Path(CGRect(x: x * s, y: y * s, width: s, height: s)),
                             with: .color(AIRPGTheme.Colors.neuronActive))
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Example card

/// One taught tomato with Wally's agreement badge (✓ / ✗ by shape). Tap to select.
private struct ExampleCard: View {
    let redness: Double
    let holes: Double
    let agrees: Bool
    let selected: Bool
    let width: CGFloat
    let compact: Bool
    let action: () -> Void

    var body: some View {
        let u = AIRPGTheme.PixelScale.unit
        let spriteScale: CGFloat = width >= 56 ? 4 : 3
        Button(action: action) {
            VStack(spacing: u) {
                PixelSpriteView(sprite: PixelArt.tomato(redness: redness, holes: holes), pixelSize: spriteScale)
                PixelSpriteView(sprite: agrees ? PixelArt.markYes : PixelArt.markNo, pixelSize: spriteScale)
            }
            .frame(width: width, height: compact ? 92 : 104 - AIRPGTheme.Shape.depth)
            .padding(.bottom, AIRPGTheme.Shape.depth)
            .background(PixelPanelBackground(
                fill: selected ? AIRPGTheme.Palette.tealLight : AIRPGTheme.Colors.surface,
                shade: selected ? AIRPGTheme.Palette.teal : AIRPGTheme.Colors.surfaceShade))
            .offset(y: selected ? -u : 0)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Oops chart

/// Stepped coral line of the loss over ticks, on the same 0...0.25 scale as the meter.
private struct OopsChart: View {
    let history: [Double]
    let compact: Bool

    var body: some View {
        Canvas(rendersAsynchronously: false) { context, size in
            draw(context, size: size)
        }
        .frame(minHeight: compact ? 32 : 48, maxHeight: compact ? 32 : 48)
        .accessibilityHidden(true)
        .accessibilityIdentifier("train.chart")
    }

    private func draw(_ context: GraphicsContext, size: CGSize) {
        let u = AIRPGTheme.PixelScale.unit
        let line = u * 2
        func snap(_ v: CGFloat) -> CGFloat { (v / u).rounded() * u }
        // Sand baseline at 0.
        context.fill(Path(CGRect(x: 0, y: size.height - u, width: size.width, height: u)),
                     with: .color(AIRPGTheme.Colors.oopsEmpty))
        guard !history.isEmpty else { return }
        let ticks = max(TrainingSession.ticksPerRound, history.count - 1)
        let dx = (size.width - line) / CGFloat(ticks)
        let usable = size.height - u - line
        func y(_ loss: Double) -> CGFloat { snap(usable * (1 - CGFloat(min(1, loss / 0.25)))) }
        for (index, loss) in history.enumerated() {
            let x0 = snap(CGFloat(index) * dx)
            let x1 = index + 1 < history.count ? snap(CGFloat(index + 1) * dx) : x0
            let yy = y(loss)
            context.fill(Path(CGRect(x: x0, y: yy, width: max(x1 - x0, 0) + line, height: line)),
                         with: .color(AIRPGTheme.Colors.oops))
            if index + 1 < history.count {
                let ny = y(history[index + 1])
                let top = min(yy, ny), bottom = max(yy, ny)
                context.fill(Path(CGRect(x: x1, y: top, width: line, height: bottom - top + line)),
                             with: .color(AIRPGTheme.Colors.oops))
            }
        }
        // Latest value: ink-outlined dot.
        let lastX = snap(CGFloat(history.count - 1) * dx)
        let lastY = y(history[history.count - 1])
        let dot = CGRect(x: lastX - u, y: lastY - u, width: line + u * 2, height: line + u * 2)
        context.fill(Path(dot), with: .color(AIRPGTheme.Colors.outline))
        context.fill(Path(dot.insetBy(dx: u, dy: u)), with: .color(AIRPGTheme.Colors.oops))
    }
}

#Preview {
    TrainView(flow: GameFlow(stage: .train))
}
