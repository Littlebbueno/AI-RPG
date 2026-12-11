import SwiftUI

/// Train scene: each press of Train runs a round of real gradient descent and the player watches
/// the connections change, the oops meter drop and Pip's guesses come to agree with the examples.
struct TrainView: View {
    @Bindable var flow: GameFlow

    static let startLine = "Press Train and watch my brain learn!"
    static let runningLine = "Thinking… nudging my connections!"
    static let agreeLine = "I agree with all your examples now!"
    static let mixedLine = "I still mix some up. Train me again?"

    @State private var running = false
    @State private var selected = 0
    /// Help lines being explained in the bubble (intro or a "?" replay); nil when no help shows.
    @State private var helpLines: [String]?
    @State private var helpIndex = 0
    @State private var helpStarts = Set<Int>()
    @State private var helpIsIntro = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var session: TrainingSession? { flow.training }
    private var stepCount: Int { session?.stepCount ?? 0 }
    private var accuracy: Double { session?.accuracy ?? 0 }

    private var helping: Bool { helpLines != nil }

    private var dialogue: String {
        if let helpLines { return helpLines[helpIndex] }
        if running { return Self.runningLine }
        if stepCount == 0 { return Self.startLine }
        return accuracy == 1 ? Self.agreeLine : Self.mixedLine
    }

    private var pipFace: PixelSprite {
        if helping { return helpStarts.contains(helpIndex) ? PixelArt.pipHappy : PixelArt.pip }
        if running { return PixelArt.pipThinking }
        return accuracy == 1 ? PixelArt.pipHappy : PixelArt.pip
    }

    var body: some View {
        GeometryReader { proxy in
            let compact = proxy.size.height < 760
            // Short phones (under 900 pt) also need room for the dialogue bar below the content.
            let tight = proxy.size.height < 900
            let contentWidth = min(proxy.size.width, AIRPGTheme.Layout.maxContentWidth) - AIRPGTheme.Spacing.screen * 2
            VStack(spacing: 0) {
                TopSkyBand()

                VStack(spacing: compact ? AIRPGTheme.Spacing.s : AIRPGTheme.Spacing.m) {
                    if let session {
                        BrainPanel(network: session.network,
                                   input: session.examples.indices.contains(selected)
                                       ? session.examples[selected].input : [0, 0],
                                   minHeight: tight ? 120 : 168)
                            .frame(maxHeight: .infinity)
                            // While Pip explains the Oops meter, the brain steps back (design §11).
                            .opacity(helping ? 0.3 : 1)
                        appleRow(session: session, width: contentWidth, compact: compact)
                        oopsPanel(session: session, compact: compact || tight)
                    }
                    actions
                }
                .padding(.horizontal, AIRPGTheme.Spacing.screen)
                .padding(.top, compact ? AIRPGTheme.Spacing.s : AIRPGTheme.Spacing.m)
                .padding(.bottom, DialogueLayout.buttonGap)
                .frame(maxWidth: AIRPGTheme.Layout.maxContentWidth)
                .frame(maxWidth: .infinity)

                DialogueBar(face: pipFace, dialogue: dialogue,
                            pipIdentifier: "train.pip", dialogueIdentifier: "train.dialogue",
                            pipScale: DialogueLayout.pipScale(proxy.size),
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
                beginHelp(TrainHelp.introLines, starts: TrainHelp.lineStarts(for: TrainHelp.introTopics), intro: true)
            }
        }
    }

    // MARK: Apple row

    private func appleRow(session: TrainingSession, width: CGFloat, compact: Bool) -> some View {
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
                    let description = index < labelled.count ? labelled[index].apple.spokenDescription : "Apple"
                    let redness = session.examples[index].input[0]
                    ExampleCard(redness: redness, agrees: agreements[index], selected: index == selected,
                                width: cardWidth, compact: compact) {
                        selected = index
                    }
                    .accessibilityLabel("\(description), taught \(taughtRipe ? "ripe" : "not yet"), Pip \(agreements[index] ? "agrees" : "disagrees")")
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
                    .accessibilityHint("How wrong Pip's guesses are")
                    .accessibilityIdentifier("train.oops")
                helpKey(label: "What is the Oops meter?", identifier: "train.oopsHelp", enabled: !running && !helping) {
                    beginHelp(TrainHelp.lines(for: .oops), starts: [0], intro: false)
                }
            }
            HStack {
                Text("Oops = how wrong Pip is")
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
        // The four glow brackets mark the panel Pip is talking about during Oops help.
        .overlay {
            if helping {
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

    private func beginHelp(_ lines: [String], starts: Set<Int>, intro: Bool) {
        helpLines = lines
        helpStarts = starts
        helpIndex = 0
        helpIsIntro = intro
    }

    private func advanceHelp() {
        guard let lines = helpLines else { return }
        if helpIndex + 1 < lines.count {
            change { helpIndex += 1 }
            return
        }
        change { helpLines = nil }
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
                PixelText("Test Pip", pixelSize: AIRPGTheme.PixelScale.icon)
            }
            .buttonStyle(PixelButtonStyle(kind: .secondary))
            .disabled(running || stepCount == 0 || helping)
            .accessibilityLabel("Test Pip")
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

/// The 2-4-1 network on a dark panel: line thickness/style from each weight, neurons lit by the selected apple.
private struct BrainPanel: View {
    let network: NeuralNetwork
    let input: [Double]
    let minHeight: CGFloat

    private let neuronScale = AIRPGTheme.Network.neuronScale
    private var neuronSize: CGFloat { neuronScale * 8 }

    var body: some View {
        GeometryReader { proxy in
            let layout = Layout(size: proxy.size, hidden: network.hiddenWeights.count)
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
                ForEach(0..<layout.inputs.count, id: \.self) { i in
                    neuron(activation: input[i]).position(layout.inputs[i])
                }
                ForEach(0..<layout.hidden.count, id: \.self) { j in
                    neuron(activation: hidden[j]).position(layout.hidden[j])
                }
                neuron(activation: output[0]).position(layout.outputs[0])

                label("red").position(x: layout.inputs[0].x - neuronSize - 4, y: layout.inputs[0].y)
                label("size").position(x: layout.inputs[1].x - neuronSize - 4, y: layout.inputs[1].y)
                label("ripe?").position(x: layout.outputs[0].x + neuronSize + 8, y: layout.outputs[0].y)
            }
        }
        .frame(minHeight: minHeight)
        .padding(AIRPGTheme.Spacing.s)
        .background(PixelPanelBackground(fill: AIRPGTheme.Colors.brainBackground, shade: AIRPGTheme.Colors.brainBackground))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Pip's brain: 2 inputs, 4 hidden neurons, 1 output")
        .accessibilityIdentifier("train.brain")
    }

    private struct Layout {
        let inputs: [CGPoint]
        let hidden: [CGPoint]
        let outputs: [CGPoint]

        init(size: CGSize, hidden count: Int) {
            func snap(_ v: CGFloat) -> CGFloat { (v / AIRPGTheme.PixelScale.unit).rounded() * AIRPGTheme.PixelScale.unit }
            let w = size.width, h = size.height
            let xIn = snap(w * 0.26), xHidden = snap(w * 0.52), xOut = snap(w * 0.78)
            inputs = [CGPoint(x: xIn, y: snap(h * 0.3)), CGPoint(x: xIn, y: snap(h * 0.7))]
            hidden = (0..<count).map { CGPoint(x: xHidden, y: snap(h * (0.1 + 0.8 * CGFloat($0) / CGFloat(max(count - 1, 1))))) }
            outputs = [CGPoint(x: xOut, y: snap(h * 0.5))]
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

    private func neuron(activation: Double) -> some View {
        PixelSpriteView(sprite: activation >= 0.35 ? PixelArt.neuronOn : PixelArt.neuronOff, pixelSize: neuronScale)
            .padding(neuronScale * 2)
            .overlay { if activation >= 0.5 { Halo(unit: neuronScale) } }
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .font(AIRPGTheme.Typography.caption)
            .foregroundStyle(AIRPGTheme.Colors.brainLabel)
            .fixedSize()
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

/// One taught apple with Pip's agreement badge (✓ / ✗ by shape). Tap to select.
private struct ExampleCard: View {
    let redness: Double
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
                PixelSpriteView(sprite: PixelArt.apple(redness: redness), pixelSize: spriteScale)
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
        .frame(minHeight: compact ? 32 : 48)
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

/// Four pixel corner brackets around a rectangle (glow), used to mark the panel Pip is explaining.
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
