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
    @State private var helpSteps: [HelpStep]?
    @State private var helpIndex = 0
    @State private var helpIsIntro = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.horizontalSizeClass) private var sizeClass
    private var large: Bool { typeSize.isAccessibilitySize }

    private var session: TrainingSession? { flow.training }
    private var stepCount: Int { session?.stepCount ?? 0 }
    private var accuracy: Double { session?.accuracy ?? 0 }

    private var helping: Bool { helpSteps != nil }

    /// The help line on screen, if a help sequence is running.
    private var helpStep: HelpStep? {
        guard let helpSteps, helpSteps.indices.contains(helpIndex) else { return nil }
        return helpSteps[helpIndex]
    }

    /// Spec 018: while the brain or learning lines play, everything but the brain and Pip is hidden.
    private var focusMode: Bool {
        guard let helpStep else { return false }
        return TrainHelp.isFocusMode(for: helpStep.topic)
    }

    /// The learning step shown on the brain now (spec 019): lines 1 to 4 of the `.learning` topic.
    private var learningStage: LearningStage? {
        guard let helpStep, helpStep.topic == .learning else { return nil }
        return TrainHelp.learningStage(line: helpStep.line)
    }

    /// Spec 018: the brain, centred in the free area above the dialogue bar. Width = min(free width, 560);
    /// the network grows to width x 0.85 when the height allows, never below the normal panel; on iPad
    /// neurons go to 6 and every focus size is x1.5.
    private func focusBrain(session: TrainingSession, tight: Bool) -> some View {
        GeometryReader { proxy in
            let base = sizeClass == .regular ? AIRPGTheme.Focus.padFactor : 1
            let width = min(proxy.size.width, AIRPGTheme.Focus.maxWidth)
            let padding = (tight ? AIRPGTheme.Spacing.xs : AIRPGTheme.Spacing.s) * 2
            let hasRows = learningStage != nil
            // Chrome around the diagram: panel padding, one 8 pt gap and the legend row (26 pt at the largest text).
            let chrome: (CGFloat) -> CGFloat = { k in
                padding + AIRPGTheme.Spacing.xs + 26
                    + (hasRows ? LearningRows.height(scale: k) + AIRPGTheme.Spacing.xs : 0)
            }
            // Everything must fit with 12 pt to spare on each side (the bubble below): if it does not at full size,
            // the whole diagram steps down one art pixel at a time (4 -> 3 -> 2 pt per art pixel on phones).
            let room = max(0, proxy.size.height - AIRPGTheme.Spacing.s * 2)
            let basePixel = Int((AIRPGTheme.PixelScale.unit * base).rounded())
            let k = stride(from: basePixel, through: 2, by: -1)
                .map { CGFloat($0) / AIRPGTheme.PixelScale.unit }
                .first { BrainPanel.normalHeight(scale: $0) + chrome($0) <= room } ?? 0.5
            let normal = BrainPanel.normalHeight(scale: k)
            let network = max(normal, min(width * AIRPGTheme.Focus.maxAspect, room - chrome(k)))
            brainPanel(session: session, minHeight: normal, tight: tight, scale: k, diagramHeight: network)
                .frame(width: width)
                .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .transition(.opacity)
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

    private var pipFace: PixelSprite {
        if let helpStep { return helpStep.line == 0 ? PixelArt.pipHappy : PixelArt.pip }
        if running { return PixelArt.pipThinking }
        return accuracy == 1 ? PixelArt.pipHappy : PixelArt.pip
    }

    var body: some View {
        GeometryReader { proxy in
            if large {
                largeBody(proxy)
            } else if proxy.size.height < AIRPGTheme.ShortPhone.maxHeight {
                shortBody(proxy)
            } else {
            let compact = proxy.size.height < 760
            // Short phones (under 900 pt) also need room for the dialogue bar below the content.
            let tight = proxy.size.height < 900
            let contentWidth = min(proxy.size.width, AIRPGTheme.Layout.maxContentWidth) - AIRPGTheme.Spacing.screen * 2
            VStack(spacing: 0) {
                TopSkyBand()

                VStack(spacing: tight ? AIRPGTheme.Spacing.xs : AIRPGTheme.Spacing.m) {
                    if focusMode, let session {
                        focusBrain(session: session, tight: tight)
                    } else {
                        if let session {
                            brainPanel(session: session, minHeight: 150, tight: tight)
                                .frame(maxHeight: .infinity)
                                // While Pip explains the Oops meter, the brain steps back (design §11; brain tour unchanged).
                                .opacity(helpStep?.topic == .oops ? 0.3 : 1)
                            appleRow(session: session, width: contentWidth, compact: compact)
                                .transition(.opacity)
                            oopsPanel(session: session, compact: compact || tight)
                                .transition(.opacity)
                        }
                        actions
                            .transition(.opacity)
                    }
                }
                .padding(.horizontal, AIRPGTheme.Spacing.screen)
                .padding(.top, focusMode ? AIRPGTheme.Spacing.m : (tight ? AIRPGTheme.Spacing.xs : AIRPGTheme.Spacing.m))
                .padding(.bottom, focusMode ? AIRPGTheme.Spacing.m : (tight ? AIRPGTheme.Spacing.m : DialogueLayout.buttonGap))
                // Focus mode picks its own width (560 on iPad), so the 560 cap of the normal screen steps aside.
                .frame(maxWidth: focusMode ? .infinity : AIRPGTheme.Layout.maxContentWidth)
                .frame(maxWidth: .infinity)

                DialogueBar(face: pipFace, dialogue: dialogue,
                            pipIdentifier: "train.pip", dialogueIdentifier: "train.dialogue",
                            pipScale: DialogueLayout.pipScale(proxy.size),
                            onTap: { advanceHelp() }) {
                    if helping { DialogueNextButton(identifier: "train.dialogueNext", action: advanceHelp) }
                }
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

    // MARK: iPhone SE at default text size (spec 016 AC11)

    /// The brain needs about 230 pt and the bubble up to 166 pt, which together with the example row,
    /// the Oops panel and the buttons is taller than the SE. The scene scrolls above the pinned
    /// Train / Test buttons and the dialogue bar; the content is the same as on taller phones.
    private func shortBody(_ proxy: GeometryProxy) -> some View {
        let contentWidth = min(proxy.size.width, AIRPGTheme.Layout.maxContentWidth) - AIRPGTheme.Spacing.screen * 2
        return VStack(spacing: 0) {
            TopSkyBand()
            if focusMode, let session {
                focusBrain(session: session, tight: true)
                    .padding(.horizontal, AIRPGTheme.Spacing.screen)
                    .padding(.vertical, AIRPGTheme.Spacing.s)
                    .frame(maxWidth: AIRPGTheme.Layout.maxContentWidth)
                    .frame(maxWidth: .infinity)
            } else {
                ScrollView {
                    VStack(spacing: AIRPGTheme.Spacing.xs) {
                        if let session {
                            brainPanel(session: session, minHeight: AIRPGTheme.ShortPhone.trainBrainMinHeight, tight: true)
                                .opacity(helpStep?.topic == .oops ? 0.3 : 1)
                            appleRow(session: session, width: contentWidth, compact: true)
                            oopsPanel(session: session, compact: true)
                        }
                    }
                    .padding(.horizontal, AIRPGTheme.Spacing.screen)
                    .padding(.top, AIRPGTheme.Spacing.xs)
                    .padding(.bottom, AIRPGTheme.Spacing.xs)
                    .frame(maxWidth: AIRPGTheme.Layout.maxContentWidth)
                    .frame(maxWidth: .infinity)
                }
                .scrollBounceBehavior(.basedOnSize)
                .transition(.opacity)

                actions
                    .padding(.horizontal, AIRPGTheme.Spacing.screen)
                    .padding(.vertical, AIRPGTheme.Spacing.xs)
                    .frame(maxWidth: AIRPGTheme.Layout.maxContentWidth)
                    .frame(maxWidth: .infinity)
                    .transition(.opacity)
            }

            DialogueBar(face: pipFace, dialogue: dialogue,
                        pipIdentifier: "train.pip", dialogueIdentifier: "train.dialogue",
                        pipScale: DialogueLayout.pipScale(proxy.size),
                        onTap: { advanceHelp() }) {
                if helping { DialogueNextButton(identifier: "train.dialogueNext", action: advanceHelp) }
            }
        }
    }

    // MARK: Accessibility text sizes (spec 016)

    /// Everything scrolls, Train / Test Pip stay pinned above the dialogue bar.
    private func largeBody(_ proxy: GeometryProxy) -> some View {
        let margin = AIRPGTheme.Layout.accessibilityMargin
        let contentWidth = min(proxy.size.width, AIRPGTheme.Layout.maxContentWidth) - margin * 2
        return VStack(spacing: 0) {
            TopSkyBand()
            if focusMode, let session {
                focusBrain(session: session, tight: false)
                    .padding(.horizontal, margin)
                    .padding(.vertical, AIRPGTheme.Spacing.m)
                    .frame(maxWidth: AIRPGTheme.Layout.maxContentWidth)
                    .frame(maxWidth: .infinity)
            } else {
                ScrollView {
                    VStack(spacing: AIRPGTheme.Spacing.m) {
                        if let session {
                            brainPanel(session: session, minHeight: 170, tight: false)
                                .opacity(helpStep?.topic == .oops ? 0.3 : 1)
                            appleGrid(session: session, width: contentWidth)
                            oopsPanel(session: session, compact: false)
                        }
                    }
                    .padding(.horizontal, margin)
                    .padding(.vertical, AIRPGTheme.Spacing.m)
                    .frame(maxWidth: AIRPGTheme.Layout.maxContentWidth)
                    .frame(maxWidth: .infinity)
                }
                .scrollBounceBehavior(.basedOnSize)
                .transition(.opacity)

                actions
                    .padding(.horizontal, margin)
                    .padding(.vertical, AIRPGTheme.Spacing.s)
                    .frame(maxWidth: AIRPGTheme.Layout.maxContentWidth)
                    .frame(maxWidth: .infinity)
                    .transition(.opacity)
            }

            DialogueBar(face: pipFace, dialogue: dialogue,
                        pipIdentifier: "train.pip", dialogueIdentifier: "train.dialogue",
                        pipScale: DialogueLayout.pipScale(proxy.size, accessibilitySize: true),
                        onTap: { advanceHelp() },
                        bubbleMaxFraction: focusMode && proxy.size.height < AIRPGTheme.ShortPhone.maxHeight
                            ? AIRPGTheme.Focus.compactBubbleMaxFraction : nil,
                        screenHeight: proxy.size.height) {
                if helping { DialogueNextButton(identifier: "train.dialogueNext", action: advanceHelp) }
            }
        }
    }

    /// Example cards wrapped into rows (no sideways scrolling).
    private func appleGrid(session: TrainingSession, width: CGFloat) -> some View {
        let count = session.examples.count
        let gap = AIRPGTheme.PixelScale.unit * 2
        let cardWidth: CGFloat = 48
        let perRow = max(1, Int((width + gap) / (cardWidth + gap)))
        let agreements = session.agreements
        let labelled = flow.teaching.labelled
        let rows = stride(from: 0, to: count, by: perRow).map { Array($0..<min($0 + perRow, count)) }
        return VStack(alignment: .leading, spacing: gap) {
            ForEach(rows, id: \.self) { row in
                HStack(spacing: gap) {
                    ForEach(row, id: \.self) { index in
                        let taughtBest = session.examples[index].target[0] >= 0.5
                        let description = index < labelled.count ? labelled[index].apple.spokenDescription : "Apple"
                        ExampleCard(redness: session.examples[index].input[0], damage: session.examples[index].input[1],
                                    agrees: agreements[index], selected: index == selected,
                                    width: cardWidth, compact: false) {
                            selected = index
                        }
                        .accessibilityLabel("\(description), taught \(taughtBest ? "best" : "not best"), Pip \(agreements[index] ? "agrees" : "disagrees")")
                        .accessibilityAddTraits(index == selected ? .isSelected : [])
                        .accessibilityIdentifier("train.example.\(index)")
                    }
                }
            }
        }
        .padding(.top, AIRPGTheme.PixelScale.unit)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Brain panel: network, legend and the "?" key

    private func brainPanel(session: TrainingSession, minHeight: CGFloat, tight: Bool,
                            scale: CGFloat = 1, diagramHeight: CGFloat? = nil) -> some View {
        let stage = learningStage
        let sizes = AIRPGTheme.Focus.panelMaxTextSize
        return Group {
            if let stage, let example = session.examples.first {
                let demo = LearningDemo(network: session.network, example: example)
                LearningClock(stage: stage) { frame in
                    brainContent(session: session, minHeight: minHeight, scale: scale, diagramHeight: diagramHeight,
                                 learning: (stage, frame, demo))
                }
                .id(stage)
            } else {
                brainContent(session: session, minHeight: minHeight, scale: scale, diagramHeight: diagramHeight,
                             learning: nil)
            }
        }
        // Focus mode: text in the panel stops growing at .xxxLarge, so the labelled diagram stays readable.
        .dynamicTypeSize(focusMode ? DynamicTypeSize.xSmall...sizes : DynamicTypeSize.xSmall...DynamicTypeSize.accessibility5)
        .padding(tight ? AIRPGTheme.Spacing.xs : AIRPGTheme.Spacing.s)
        .background(PixelPanelBackground(fill: AIRPGTheme.Colors.brainBackground,
                                         shade: AIRPGTheme.Colors.brainBackground))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Pip's brain: 2 inputs, 4 hidden neurons, 1 output")
        .accessibilityIdentifier("train.brain")
    }

    private func brainContent(session: TrainingSession, minHeight: CGFloat, scale: CGFloat, diagramHeight: CGFloat?,
                              learning: (stage: LearningStage, frame: LearningFrame, demo: LearningDemo)?) -> some View {
        // In focus mode the diagram always uses the labelled layout (text is capped at .xxxLarge).
        let panelLarge = large && !focusMode
        let shown = learning.map { $0.demo.shown(stage: $0.stage, frame: $0.frame) }
        return VStack(spacing: AIRPGTheme.Spacing.xs) {
            BrainPanel(network: session.network,
                       input: learning?.demo.example.input
                           ?? (session.examples.indices.contains(selected) ? session.examples[selected].input : [0, 0]),
                       focus: learning == nil ? currentFocus : nil,
                       minHeight: minHeight,
                       large: panelLarge,
                       scale: scale,
                       spread: diagramHeight != nil,
                       learning: learning?.stage,
                       learningFrame: learning?.frame,
                       shown: shown,
                       fitText: focusMode)
                .frame(height: diagramHeight)
            if panelLarge {
                HStack(alignment: .bottom, spacing: AIRPGTheme.Spacing.xs) {
                    BrainLegend()
                    Spacer(minLength: 0)
                    if !focusMode { brainHelpKey }
                }
            } else {
                HStack(spacing: 0) {
                    BrainLegend()
                    Spacer(minLength: 0)
                }
            }
            if let learning, let shown {
                LearningRows(stage: learning.stage, frame: learning.frame, demo: learning.demo, shown: shown, scale: scale)
            }
        }
        // The "?" key floats over the brain's empty bottom-right corner, so the legend row stays one
        // line tall and the panel needs no extra height for it.
        .overlay(alignment: .bottomTrailing) {
            if !panelLarge && !focusMode { brainHelpKey }
        }
    }

    private var brainHelpKey: some View {
        helpKey(label: "What is Pip's brain?", identifier: "train.brainHelp",
                enabled: !running && !helping) {
            beginHelp(TrainHelp.brainHelpTopics, intro: false)
        }
    }

    // MARK: Apple row

    private func appleRow(session: TrainingSession, width: CGFloat, compact: Bool) -> some View {
        let count = session.examples.count
        let gap = AIRPGTheme.PixelScale.unit * 2
        let fit = (width - gap * CGFloat(max(count - 1, 0))) / CGFloat(max(count, 1))
        let cardWidth = min(56, max(48, (fit / AIRPGTheme.PixelScale.unit).rounded(.down) * AIRPGTheme.PixelScale.unit))
        let agreements = session.agreements
        let labelled = flow.teaching.labelled
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: gap) {
                ForEach(0..<count, id: \.self) { index in
                    let taughtBest = session.examples[index].target[0] >= 0.5
                    let description = index < labelled.count ? labelled[index].apple.spokenDescription : "Apple"
                    let redness = session.examples[index].input[0]
                    let damage = session.examples[index].input[1]
                    ExampleCard(redness: redness, damage: damage, agrees: agreements[index], selected: index == selected,
                                width: cardWidth, compact: compact) {
                        selected = index
                    }
                    .accessibilityLabel("\(description), taught \(taughtBest ? "best" : "not best"), Pip \(agreements[index] ? "agrees" : "disagrees")")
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
            if large {
                ZStack(alignment: .topTrailing) {
                    OopsMeter(value: Double(session.oopsPercent) / 100, segments: 8)
                        .accessibilityLabel("Oops meter")
                        .accessibilityValue("\(session.oopsPercent)%")
                        .accessibilityHint("How wrong Pip's guesses are")
                        .accessibilityIdentifier("train.oops")
                    helpKey(label: "What is the Oops meter?", identifier: "train.oopsHelp", enabled: !running && !helping) {
                        beginHelp([.oops], intro: false)
                    }
                }
                Text("Oops = how wrong Pip is")
                    .font(AIRPGTheme.Typography.caption)
                    .foregroundStyle(AIRPGTheme.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("train.oopsCaption")
                Text("Steps: \(session.stepCount)")
                    .font(AIRPGTheme.Typography.caption)
                    .foregroundStyle(AIRPGTheme.Colors.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("train.steps")
            } else {
            HStack(spacing: AIRPGTheme.Spacing.s) {
                OopsMeter(value: Double(session.oopsPercent) / 100, segments: 8)
                    .accessibilityLabel("Oops meter")
                    .accessibilityValue("\(session.oopsPercent)%")
                    .accessibilityHint("How wrong Pip's guesses are")
                    .accessibilityIdentifier("train.oops")
                helpKey(label: "What is the Oops meter?", identifier: "train.oopsHelp", enabled: !running && !helping) {
                    beginHelp([.oops], intro: false)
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
            }
            OopsChart(history: session.lossHistory, compact: compact)
        }
        .pixelPanel(padding: AIRPGTheme.Spacing.s)
        .accessibilityElement(children: .contain)
        // The four glow brackets mark the panel Pip is talking about during Oops help.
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
        change {
            helpSteps = topics.flatMap { topic in
                TrainHelp.lines(for: topic).enumerated().map { HelpStep(topic: topic, line: $0.offset, text: $0.element) }
            }
            helpIndex = 0
            helpIsIntro = intro
        }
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
        // One short fade (0.25 s) into and out of focus mode (spec 018); instant with Reduce Motion.
        if reduceMotion { body() } else { withAnimation(.easeInOut(duration: AIRPGTheme.Motion.standard), body) }
    }

    // MARK: Buttons

    @ViewBuilder
    private var actions: some View {
        if large {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: AIRPGTheme.Spacing.m) { trainButton; testButton }
                VStack(spacing: AIRPGTheme.Spacing.s) { trainButton; testButton }
            }
        } else {
            HStack(spacing: AIRPGTheme.Spacing.m) { trainButton; testButton }
        }
    }

    private var trainButton: some View {
            Button(action: train) {
                PixelText("Train", pixelSize: AIRPGTheme.PixelScale.button)
            }
            .buttonStyle(PixelButtonStyle())
            .disabled(running || session == nil || helping)
            .accessibilityLabel("Train")
            .accessibilityIdentifier("train.train")
    }

    private var testButton: some View {
            Button { flow.advance() } label: {
                PixelText("Test Pip", pixelSize: AIRPGTheme.PixelScale.button)
            }
            .buttonStyle(PixelButtonStyle(kind: .secondary))
            .disabled(running || stepCount == 0 || helping)
            .accessibilityLabel("Test Pip")
            .accessibilityIdentifier("train.test")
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
/// Column labels sit above the network; while a brain line shows, the focused part stays lit and the rest dims.
private struct BrainPanel: View {
    let network: NeuralNetwork
    let input: [Double]
    let focus: BrainPart?
    let minHeight: CGFloat
    /// Spec 016: at the accessibility text sizes the diagram has no text; labels go in a column below.
    var large = false
    /// Spec 018: 1 on phones, `Focus.padFactor` on iPad while the brain is explained alone (neurons 4 -> 6).
    var scale: CGFloat = 1
    /// Focus mode: neurons of a column spread up to 1.5x further apart when the panel is taller than the normal one.
    var spread = false
    /// Spec 019: the learning step on screen and what it shows now (nil outside the learning lines).
    var learning: LearningStage?
    var learningFrame: LearningFrame?
    var shown: LearningDemo.Shown?
    /// Focus mode: labels and readouts share one size that shrinks to fit (never truncated).
    var fitText = false
    @Environment(\.dynamicTypeSize) private var typeSize

    private var neuronScale: CGFloat { AIRPGTheme.Network.neuronScale * scale }
    private var neuronSize: CGFloat { neuronScale * 8 }
    private let dimmed: Double = 0.3
    private let labelY: CGFloat = 8
    /// Gap between a neuron sprite and its readout: 2 art px (clears the halo).
    private let readoutGap: CGFloat = 8

    var body: some View {
        if large {
            VStack(alignment: .leading, spacing: AIRPGTheme.Spacing.s) {
                diagram
                readoutColumn
            }
        } else {
            diagram
        }
    }

    /// Height of the diagram in the normal Train panel (focus mode never goes below it).
    static func normalHeight(scale: CGFloat) -> CGFloat {
        Layout.minHeight(hidden: 4, topClear: Layout.topClear * scale, scale: scale)
    }

    private var topClear: CGFloat { (large ? 16 : Layout.topClear) * scale }

    private var diagram: some View {
        GeometryReader { proxy in
            let plan: BrainTextPlan? = fitText && !large
                ? BrainTextMetrics.plan(width: proxy.size.width, scale: scale, half: neuronSize / 2,
                                        readoutGap: readoutGap, typeSize: typeSize)
                : nil
            let layout = Layout(size: proxy.size, hidden: network.hiddenWeights.count, topClear: topClear, scale: scale,
                                spread: spread, columns: plan.map { ($0.xIn, $0.xHidden, $0.xOut) })
            let lines = shown?.lines ?? network
            let hidden = shown?.hidden ?? network.hiddenActivations(for: input)
            let output = [shown?.outputDrawn ?? network.predict(input)[0]]
            // The number in the readout is the real answer even while its neuron is still unlit.
            let answer = [shown?.output ?? output[0]]
            let hiddenCount = lines.hiddenWeights.count
            ZStack(alignment: .topLeading) {
                Canvas(rendersAsynchronously: false) { context, _ in
                    for (j, row) in lines.hiddenWeights.enumerated() {
                        for (i, w) in row.enumerated() {
                            let id = LearningDemo.hiddenConnection(input: i, hidden: j, hiddenCount: hiddenCount)
                            drawConnection(context, from: layout.inputs[i], to: layout.hidden[j], weight: w, id: id)
                        }
                    }
                    for (k, row) in lines.outputWeights.enumerated() {
                        for (j, w) in row.enumerated() {
                            let id = LearningDemo.outputConnection(hidden: j, inputCount: layout.inputs.count, hiddenCount: hiddenCount)
                            drawConnection(context, from: layout.hidden[j], to: layout.outputs[k], weight: w, id: id)
                        }
                    }
                    drawLearningOverlay(context, layout: layout, lines: lines)
                }
                .opacity(focus == nil || focus == .connections ? 1 : dimmed)

                ForEach(0..<layout.inputs.count, id: \.self) { i in
                    neuron(activation: input[i])
                        .position(layout.inputs[i])
                        .opacity(opacity(for: .inputs))
                }
                ForEach(0..<layout.hidden.count, id: \.self) { j in
                    neuron(activation: hidden[j])
                        .position(layout.hidden[j])
                        .opacity(opacity(for: .hidden))
                }
                neuron(activation: output[0])
                    .position(layout.outputs[0])
                    .opacity(opacity(for: .output))

                if !large {
                    readout(name: "redness", value: input[0], part: .inputs, alignment: .trailing,
                            width: layout.inputReadoutWidth, identifier: "train.brainInput.red", font: plan?.font)
                        .position(x: layout.inputs[0].x - neuronSize / 2 - readoutGap - layout.inputReadoutWidth / 2,
                                  y: layout.inputs[0].y)
                    readout(name: "damage", value: input[1], part: .inputs, alignment: .trailing,
                            width: layout.inputReadoutWidth, identifier: "train.brainInput.damage", font: plan?.font)
                        .position(x: layout.inputs[1].x - neuronSize / 2 - readoutGap - layout.inputReadoutWidth / 2,
                                  y: layout.inputs[1].y)
                    readout(name: "best?", value: answer[0], part: .output, alignment: .leading,
                            width: layout.outputReadoutWidth, identifier: "train.brainOutput", font: plan?.font)
                        .position(x: layout.outputs[0].x + neuronSize / 2 + readoutGap + layout.outputReadoutWidth / 2,
                                  y: layout.outputs[0].y)

                    let labelMax = max(40, layout.hidden[0].x - layout.inputs[0].x - 2)
                    let labelFont = plan?.font
                    columnLabel("What Pip sees", part: .inputs, identifier: "train.brainLabel.inputs", maxWidth: labelMax, font: labelFont)
                        .position(x: layout.inputs[0].x, y: labelY)
                    columnLabel("Thinking", part: .hidden, identifier: "train.brainLabel.hidden", maxWidth: labelMax, font: labelFont)
                        .position(x: layout.hidden[0].x, y: labelY)
                    columnLabel("Answer", part: .output, identifier: "train.brainLabel.output", maxWidth: labelMax, font: labelFont)
                        .position(x: layout.outputs[0].x, y: labelY)
                }

                if let focus, let rect = focusRect(focus, layout: layout, size: proxy.size, labelWidths: plan?.labelWidths) {
                    Brackets(rect: rect)
                }
                // Check: coral brackets on the answer, the neuron whose number is compared with yours.
                if learning == .check {
                    let o = layout.outputs[0], u = AIRPGTheme.PixelScale.unit * scale
                    // Close on the sides (the readout text starts 8 pt from the neuron), so "46%" stays clear.
                    let sideMargin = min(u, readoutGap - 4)
                    Brackets(rect: CGRect(x: o.x - neuronSize / 2 - sideMargin, y: o.y - neuronSize / 2 - u * 3,
                                          width: neuronSize + sideMargin * 2, height: neuronSize + u * 6),
                             color: AIRPGTheme.Palette.coral)
                }
            }
        }
        .frame(minHeight: max(large ? 0 : minHeight,
                              Layout.minHeight(hidden: network.hiddenWeights.count, topClear: topClear, scale: scale)))
    }

    /// Guess: glow pulses travelling along the strong lines (spec 019); Reduce Motion: a ">" in the middle of each line.
    private func drawLearningOverlay(_ context: GraphicsContext, layout: Layout, lines: NeuralNetwork) {
        guard learning == .guess, let f = learningFrame else { return }
        let size = AIRPGTheme.Learning.pulse * scale, tip = AIRPGTheme.PixelScale.unit * scale
        let step = AIRPGTheme.PixelScale.unit * scale
        func snap(_ v: CGFloat) -> CGFloat { (v / step).rounded() * step }
        func pulse(at p: CGPoint) {
            let c = CGPoint(x: snap(p.x), y: snap(p.y))
            let core = CGRect(x: c.x - size / 2, y: c.y - size / 2, width: size, height: size)
            for (dx, dy) in [(-1.0, 0.0), (1.0, 0.0), (0.0, -1.0), (0.0, 1.0)] {
                let tipRect = CGRect(x: c.x + dx * (size / 2 + tip / 2) - tip / 2,
                                     y: c.y + dy * (size / 2 + tip / 2) - tip / 2, width: tip, height: tip)
                context.fill(Path(tipRect), with: .color(AIRPGTheme.Palette.glow))
            }
            context.fill(Path(core), with: .color(AIRPGTheme.Palette.glowLight))
        }
        func chevron(at p: CGPoint) {
            let c = CGPoint(x: snap(p.x), y: snap(p.y))
            for (dx, dy) in [(-1.5, -1.5), (-0.5, -0.5), (-1.5, 0.5)] {
                context.fill(Path(CGRect(x: c.x + dx * tip, y: c.y + dy * tip, width: tip, height: tip)),
                             with: .color(AIRPGTheme.Palette.glowLight))
            }
        }
        func at(_ a: CGPoint, _ b: CGPoint, _ t: Double) -> CGPoint {
            CGPoint(x: a.x + (b.x - a.x) * CGFloat(t), y: a.y + (b.y - a.y) * CGFloat(t))
        }
        func strong(_ w: Double) -> Bool { BrainVisual.thickness(forWeight: w) >= 2 }
        for (j, row) in lines.hiddenWeights.enumerated() {
            for (i, w) in row.enumerated() {
                if let t = f.inputPulse, strong(w) { pulse(at: at(layout.inputs[i], layout.hidden[j], t)) }
                if f.chevrons { chevron(at: at(layout.inputs[i], layout.hidden[j], 0.5)) }
            }
        }
        for row in lines.outputWeights {
            for (j, w) in row.enumerated() {
                if let t = f.hiddenPulse, strong(w) { pulse(at: at(layout.hidden[j], layout.outputs[0], t)) }
                if f.chevrons { chevron(at: at(layout.hidden[j], layout.outputs[0], 0.5)) }
            }
        }
    }

    // MARK: Readout column (accessibility text sizes)

    private var readoutColumn: some View {
        let output = [shown?.output ?? network.predict(input)[0]]
        return VStack(alignment: .leading, spacing: AIRPGTheme.Spacing.s) {
            readoutGroup(title: "What Pip sees", part: .inputs, titleId: "train.brainLabel.inputs") {
                columnReadout(name: "redness", value: input[0], part: .inputs, identifier: "train.brainInput.red")
                columnReadout(name: "damage", value: input[1], part: .inputs, identifier: "train.brainInput.damage")
            }
            readoutGroup(title: "Thinking", part: .hidden, titleId: "train.brainLabel.hidden") { EmptyView() }
            readoutGroup(title: "Answer", part: .output, titleId: "train.brainLabel.output") {
                columnReadout(name: "best?", value: output[0], part: .output, identifier: "train.brainOutput")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func readoutGroup<Rows: View>(title: String, part: BrainPart, titleId: String,
                                          @ViewBuilder rows: () -> Rows) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(AIRPGTheme.Typography.caption)
                .foregroundStyle(focus == nil ? AIRPGTheme.Palette.lavender : labelColor(part))
                .padding(.horizontal, AIRPGTheme.Spacing.xxs)
                .background(focus == part ? AIRPGTheme.Palette.glow : Color.clear)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityLabel(title)
                .accessibilityIdentifier(titleId)
            rows()
        }
    }

    private func columnReadout(name: String, value: Double, part: BrainPart, identifier: String) -> some View {
        let dimmedPart = focus != nil && focus != part
        let text = BrainReadout.inputText(name: name, value: value)
        let top = Text(name + " ")
            .foregroundStyle(dimmedPart ? AIRPGTheme.Palette.stone : AIRPGTheme.Colors.brainLabel)
        let bottom = Text("\(BrainReadout.percent(value))%")
            .fontWeight(.bold)
            .monospacedDigit()
            .foregroundStyle(dimmedPart ? AIRPGTheme.Palette.stone : AIRPGTheme.Palette.glowLight)
        return (top + bottom)
            .font(AIRPGTheme.Typography.body)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, AIRPGTheme.Spacing.xxs)
            .accessibilityLabel(text)
            .accessibilityIdentifier(identifier)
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
    private func focusRect(_ part: BrainPart, layout: Layout, size: CGSize, labelWidths: [CGFloat]? = nil) -> CGRect? {
        let panel = CGRect(origin: .zero, size: size)
        // The brackets stand outside the label chip, so their corners never cover its letters.
        func column(_ x: CGFloat, _ index: Int) -> CGRect {
            let half = max(46, (labelWidths?[index] ?? 0) / 2 + 2)
            return CGRect(x: x - half, y: 0, width: half * 2, height: size.height).intersection(panel)
        }
        switch part {
        case .inputs: return column(layout.inputs[0].x, 0)
        case .hidden: return column(layout.hidden[0].x, 1)
        case .output: return column(layout.outputs[0].x, 2)
        case .connections: return panel
        }
    }

    // MARK: Layout

    private struct Layout {
        let inputs: [CGPoint]
        let hidden: [CGPoint]
        let outputs: [CGPoint]
        /// Room for the readouts: left of the input neurons and right of the output neuron.
        let inputReadoutWidth: CGFloat
        let outputReadoutWidth: CGFloat

        /// Distance between neighbouring neurons of a column: 11 art px, so the halos never touch (spec 010).
        static let neuronGap: CGFloat = 44
        /// Room kept under the column labels, and below the last neuron, for the halo ticks.
        static let topClear: CGFloat = 42
        static let bottomClear: CGFloat = 20

        /// Height the network needs: label row, four neurons 44 pt apart and their halos.
        static func minHeight(hidden count: Int, topClear: CGFloat = Layout.topClear, scale: CGFloat = 1) -> CGFloat {
            topClear + neuronGap * scale * CGFloat(max(count - 1, 0)) + bottomClear * scale
        }

        init(size: CGSize, hidden count: Int, topClear: CGFloat = Layout.topClear, scale: CGFloat = 1, spread: Bool = false,
             columns: (CGFloat, CGFloat, CGFloat)? = nil) {
            let grid = AIRPGTheme.PixelScale.unit * scale
            func snap(_ v: CGFloat) -> CGFloat { (v / grid).rounded() * grid }
            let w = size.width, h = size.height
            let xIn = columns?.0 ?? snap(w * 0.26), xHidden = columns?.1 ?? snap(w * 0.52), xOut = columns?.2 ?? snap(w * 0.78)
            // The network sits below the column labels and keeps 44 pt between neurons on every device.
            var gapBetween = Self.neuronGap * scale
            if spread {
                let room = (h - topClear - Self.bottomClear * scale) / CGFloat(max(count, 1))
                gapBetween = min(max(gapBetween, room), gapBetween * 1.5).rounded()
            }
            let span = gapBetween * CGFloat(max(count - 1, 0))
            let yMid = max(snap((topClear + (h - Self.bottomClear * scale)) / 2), topClear + span / 2)
            inputs = [CGPoint(x: xIn, y: yMid - gapBetween / 2), CGPoint(x: xIn, y: yMid + gapBetween / 2)]
            hidden = (0..<count).map { CGPoint(x: xHidden, y: yMid - span / 2 + gapBetween * CGFloat($0)) }
            outputs = [CGPoint(x: xOut, y: yMid)]
            let half = AIRPGTheme.Network.neuronScale * scale * 4, gap: CGFloat = 8
            inputReadoutWidth = max(0, xIn - half - gap)
            outputReadoutWidth = max(0, w - (xOut + half + gap))
        }
    }

    private func drawConnection(_ context: GraphicsContext, from a: CGPoint, to b: CGPoint, weight: Double, id: Int) {
        // Nudge (spec 019): the changing lines take their new thickness; colour and dash stay with the weight's sign.
        let step = shown?.thickness[id] ?? BrainVisual.thickness(forWeight: weight)
        let positive = BrainVisual.isPositive(weight)
        var color: Color = step == 1 ? AIRPGTheme.Colors.weightWeak
            : (positive ? AIRPGTheme.Colors.weightPositiveOnDark : AIRPGTheme.Colors.weightNegative)
        if shown?.flash.contains(id) == true { color = AIRPGTheme.Palette.glowLight }
        var path = Path()
        path.move(to: a)
        path.addLine(to: b)
        let style = StrokeStyle(lineWidth: AIRPGTheme.Network.lineWidth(forThickness: step) * scale,
                                lineCap: .butt,
                                dash: positive ? [] : AIRPGTheme.Network.negativeDash.map { $0 * scale })
        context.stroke(path, with: .color(color), style: style)
    }

    /// Five looks from the value (spec 010): empty, sliver, half, almost full, full with core.
    private func neuron(activation: Double) -> some View {
        let level = BrainReadout.level(for: activation)
        return PixelSpriteView(sprite: Self.neuronSprites[level], pixelSize: neuronScale)
            .padding(neuronScale * 2)
            .overlay { if level >= 3 { Halo(unit: neuronScale, level: level) } }
    }

    private static let neuronSprites: [PixelSprite] = [
        PixelArt.neuron0, PixelArt.neuron1, PixelArt.neuron2, PixelArt.neuron3, PixelArt.neuron4,
    ]

    /// Two-line readout (name over number) for one neuron: `redness` / `50%`. One VoiceOver element: "redness 50%".
    private func readout(name: String, value: Double, part: BrainPart, alignment: Alignment,
                         width: CGFloat, identifier: String, font: Font? = nil) -> some View {
        let dimmedPart = focus != nil && focus != part
        let text = BrainReadout.inputText(name: name, value: value)
        // One Text (name, line break, number) so VoiceOver and UI tests see a single static text.
        let top = Text(name)
            .foregroundStyle(dimmedPart ? AIRPGTheme.Palette.stone : AIRPGTheme.Colors.brainLabel)
        let bottom = Text("\(BrainReadout.percent(value))%")
            .fontWeight(.bold)
            .monospacedDigit()
            .foregroundStyle(dimmedPart ? AIRPGTheme.Palette.stone : AIRPGTheme.Palette.glowLight)
        return (top + Text("\n") + bottom)
            .font(font ?? AIRPGTheme.Typography.caption)
            .multilineTextAlignment(alignment == .trailing ? .trailing : .leading)
            .lineLimit(2)
            .minimumScaleFactor(font == nil ? 0.7 : 1)
            .frame(width: width, alignment: alignment)
            .accessibilityLabel(text)
            .accessibilityIdentifier(identifier)
    }

    private func label(_ text: String, part: BrainPart) -> some View {
        Text(text)
            .font(AIRPGTheme.Typography.caption)
            .foregroundStyle(labelColor(part))
            .fixedSize()
    }

    private func columnLabel(_ text: String, part: BrainPart, identifier: String, maxWidth: CGFloat,
                             font: Font? = nil) -> some View {
        Text(text)
            .font(font ?? AIRPGTheme.Typography.caption)
            .foregroundStyle(labelColor(part))
            .lineLimit(1)
            .minimumScaleFactor(font == nil ? 0.6 : 1)
            .padding(.horizontal, AIRPGTheme.Spacing.xxs)
            .background(focus == part ? AIRPGTheme.Palette.glow : Color.clear)
            .frame(maxWidth: font == nil ? maxWidth : nil)
            .fixedSize(horizontal: font != nil, vertical: true)
            .accessibilityLabel(text)
            .accessibilityIdentifier(identifier)
    }
}

/// Four pixel corner brackets around the focused part of the brain diagram.
struct Brackets: View {
    let rect: CGRect
    var color: Color = AIRPGTheme.Palette.glow

    var body: some View {
        Canvas(rendersAsynchronously: false) { context, _ in
            let u = AIRPGTheme.PixelScale.unit
            let arm = u * 3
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

/// Legend under the network: solid = toward best, dashed = toward not best, thin vs thick = strength.
private struct BrainLegend: View {
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                // Spec 016: one item per line, text wraps instead of shrinking.
                VStack(alignment: .leading, spacing: AIRPGTheme.Spacing.xs) { items }
            } else {
                HStack(spacing: AIRPGTheme.Spacing.xs) { items }
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
        .font(AIRPGTheme.Typography.caption)
        .foregroundStyle(AIRPGTheme.Colors.brainLabel)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Solid line pushes toward best. Dashed line pushes toward not best. Thicker line is stronger. Brighter dot means a bigger number.")
        .accessibilityIdentifier("train.brainLegend")
    }

    @ViewBuilder
    private var items: some View {
        item(solid: true) { Text("best") }
        item(solid: false) { Text("not best") }
        HStack(spacing: AIRPGTheme.Spacing.xxs) {
            strengthSample
            Text("stronger")
        }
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

/// Halo around a bright neuron (1 art px ticks), drawn on a 12 art px square (8 px neuron + 2 px margin).
/// Level 3: 8 orange ticks, tight. Level 4: 12 glow ticks, the full ring with its corners.
private struct Halo: View {
    let unit: CGFloat
    let level: Int

    /// Tick offsets from the sprite's top-left corner, in art px.
    private static let level3: [(CGFloat, CGFloat)] = [
        (3, -1), (4, -1), (3, 8), (4, 8), (-1, 3), (-1, 4), (8, 3), (8, 4),
    ]
    private static let level4: [(CGFloat, CGFloat)] = [
        (2, -1), (5, -1), (2, 8), (5, 8), (-1, 2), (-1, 5), (8, 2), (8, 5),
        (-1, -1), (8, -1), (-1, 8), (8, 8),
    ]

    var body: some View {
        Canvas(rendersAsynchronously: false) { context, size in
            let s = size.width / 12 // art px size; the sprite starts 2 art px in
            let ticks = level >= 4 ? Self.level4 : Self.level3
            let color = level >= 4 ? AIRPGTheme.Colors.neuronActive : AIRPGTheme.Palette.appleOrange
            for (x, y) in ticks {
                context.fill(Path(CGRect(x: (x + 2) * s, y: (y + 2) * s, width: s, height: s)), with: .color(color))
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Example card

/// One taught apple with Pip's agreement badge (✓ / ✗ by shape). Tap to select.
private struct ExampleCard: View {
    let redness: Double
    let damage: Double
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
                // Fixed 48 pt slot: every apple stands on the same baseline (spec 011).
                PixelSpriteView(sprite: PixelArt.apple(redness: redness, damage: damage),
                                pixelSize: AIRPGTheme.AppleScale.example)
                    .frame(height: AIRPGTheme.AppleScale.exampleSlot, alignment: .bottom)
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
        .frame(minHeight: compact ? 20 : 48, maxHeight: compact ? 20 : 48)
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
