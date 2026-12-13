import Foundation

/// The numbers behind the "How Pip learns" visual (spec 019): a scratch copy of the network trained with the
/// app's own `trainStep` on one apple (train.example.0 only). The real network and the training session are
/// never touched.
nonisolated struct LearningDemo: Equatable, Sendable {
    /// The network as it is now (guess, check, and the "before" of nudge).
    let before: NeuralNetwork
    let example: TrainingExample
    /// Scratch copies after each of `AIRPGTheme.Learning.repeatLaps` cumulative steps (lap 1 = 0 steps = `before`).
    let laps: [NeuralNetwork]
    /// The scratch copy after `AIRPGTheme.Learning.nudgeSteps` real step(s).
    let after: NeuralNetwork
    /// Nudge view: connection id → new thickness for the lines that change most (see `nudgedThickness(before:after:)`).
    let nudged: [Int: Int]

    init(network: NeuralNetwork, example: TrainingExample,
         lapSteps: [Int] = AIRPGTheme.Learning.repeatLaps,
         nudgeSteps: Int = AIRPGTheme.Learning.nudgeSteps,
         learningRate: Double = TrainingSession.learningRate) {
        before = network
        self.example = example
        var scratch = network
        var done = 0
        var snapshots: [NeuralNetwork] = []
        for target in lapSteps {
            while done < target {
                _ = scratch.trainStep(on: [example], learningRate: learningRate)
                done += 1
            }
            snapshots.append(scratch)
        }
        laps = snapshots
        var one = network
        for _ in 0..<nudgeSteps { _ = one.trainStep(on: [example], learningRate: learningRate) }
        after = one
        nudged = Self.nudgedThickness(before: network, after: one)
    }

    /// How best the apple is: the "you" flag sits at 100% for a best apple, 0% for a not-best one.
    var yourAnswer: Double { example.target.first ?? 0 }

    /// Connection ids: input `i` to hidden `j` = `i * hiddenCount + j`; hidden `j` to the output = `inputCount * hiddenCount + j`.
    static func hiddenConnection(input i: Int, hidden j: Int, hiddenCount: Int) -> Int { i * hiddenCount + j }
    static func outputConnection(hidden j: Int, inputCount: Int, hiddenCount: Int) -> Int { inputCount * hiddenCount + j }

    /// Weight of a connection id in a network.
    static func weight(_ id: Int, in net: NeuralNetwork) -> Double {
        let hiddenTotal = net.inputCount * net.hiddenCount
        if id < hiddenTotal { return net.hiddenWeights[id % net.hiddenCount][id / net.hiddenCount] }
        return net.outputWeights[0][id - hiddenTotal]
    }

    /// Nudge view: the `nudgeLines` connections with the biggest real change after the scratch step move one
    /// thickness step (thicker when |w| grew, thinner when it shrank). Returns connection id → new thickness.
    static func nudgedThickness(before: NeuralNetwork, after: NeuralNetwork) -> [Int: Int] {
        let total = before.inputCount * before.hiddenCount + before.hiddenCount
        var candidates: [(change: Double, id: Int, thickness: Int)] = []
        for id in 0..<total {
            let w0 = weight(id, in: before), w1 = weight(id, in: after)
            let t0 = BrainVisual.thickness(forWeight: w0)
            let t1 = abs(w1) > abs(w0) ? min(3, t0 + 1) : max(1, t0 - 1)
            if t1 != t0 { candidates.append((abs(w1 - w0), id, t1)) }
        }
        candidates.sort { $0.change != $1.change ? $0.change > $1.change : $0.id > $1.id }
        var result: [Int: Int] = [:]
        for c in candidates.prefix(AIRPGTheme.Learning.nudgeLines) { result[c.id] = c.thickness }
        return result
    }

    /// What the brain draws for a stage frame.
    struct Shown: Equatable, Sendable {
        /// Weights the lines are drawn from.
        var lines: NeuralNetwork
        /// Hidden activations drawn on the neurons (0 while they are still unlit).
        var hidden: [Double]
        /// The real answer: readout and "me" marker.
        var output: Double
        /// The answer drawn on the output neuron (0 while it is still unlit).
        var outputDrawn: Double
        /// Connection id → thickness override (nudge, after the flash).
        var thickness: [Int: Int]
        /// Connection ids drawn glowLight (nudge flash).
        var flash: Set<Int>
    }

    func shown(stage: LearningStage, frame: LearningFrame) -> Shown {
        func values(_ net: NeuralNetwork) -> (h: [Double], o: Double) {
            (net.hiddenActivations(for: example.input), net.predict(example.input)[0])
        }
        switch stage {
        case .guess, .check:
            let v = values(before)
            return Shown(lines: before, hidden: frame.hiddenLit ? v.h : [Double](repeating: 0, count: v.h.count),
                         output: v.o, outputDrawn: frame.outputLit ? v.o : 0, thickness: [:], flash: [])
        case .nudge:
            let a = values(before), b = values(after)
            let t = frame.applied ? frame.slide : 0
            let h = zip(a.h, b.h).map { $0 + ($1 - $0) * t }
            let o = a.o + (b.o - a.o) * t
            return Shown(lines: before, hidden: h, output: o, outputDrawn: o,
                         thickness: frame.applied ? nudged : [:], flash: frame.flash ? Set(nudged.keys) : [])
        case .repeatStage:
            let net = laps[min(max(frame.lap, 0), laps.count - 1)]
            let v = values(net)
            return Shown(lines: net, hidden: v.h, output: v.o, outputDrawn: v.o, thickness: [:], flash: [])
        }
    }
}

/// What the learning visual shows at a moment of a stage's loop (spec 019). Pure: the view only draws it.
nonisolated struct LearningFrame: Equatable, Sendable {
    /// Guess: glow pulses travelling input→hidden / hidden→output (progress 0...1), nil = none.
    var inputPulse: Double?
    var hiddenPulse: Double?
    var hiddenLit = true
    var outputLit = true
    var meVisible = true
    /// Reduce Motion guess frame: a ">" on the middle of every line.
    var chevrons = false
    /// Check: how much of the gap between me and you is filled (0...1), and whether a blink hides it.
    var gapFill = 1.0
    var gapHidden = false
    /// Nudge: the changing lines flash glowLight; `applied` = their new thickness and the new answer.
    var flash = false
    var applied = false
    /// Nudge slide of the answer from before to after (0...1).
    var slide = 1.0
    /// Repeat: which scratch network (index into `laps`) and which badge is lighting (0...3).
    var lap = 0
    var badge = 3

    /// The frame of `stage` at `time` seconds into its loop; `reduceMotion` gives the final still frame.
    static func at(_ time: Double, stage: LearningStage, reduceMotion: Bool) -> LearningFrame {
        let learning = AIRPGTheme.Learning.self
        switch stage {
        case .guess:
            if reduceMotion { return LearningFrame(chevrons: true) }
            let t = time.truncatingRemainder(dividingBy: learning.guessLoop)
            var f = LearningFrame()
            if t < 0.6 {
                f.inputPulse = t / 0.6; f.hiddenLit = false; f.outputLit = false; f.meVisible = false
            } else if t < 1.2 {
                f.hiddenPulse = (t - 0.6) / 0.6; f.outputLit = false; f.meVisible = false
            }
            return f
        case .check:
            if reduceMotion { return LearningFrame() }
            let t = time.truncatingRemainder(dividingBy: learning.checkLoop)
            var f = LearningFrame()
            f.gapFill = min(1, t / 0.4)
            // Two blinks after the gap is full: off at 0.6-0.8 and 1.0-1.2.
            f.gapHidden = (0.6..<0.8).contains(t) || (1.0..<1.2).contains(t)
            return f
        case .nudge:
            if reduceMotion { return LearningFrame(applied: true) }
            let t = time.truncatingRemainder(dividingBy: learning.nudgeLoop)
            var f = LearningFrame()
            // Flash twice between 0.5 and 1.0 s.
            f.flash = (0.5..<0.625).contains(t) || (0.75..<0.875).contains(t)
            f.applied = t >= 1.0
            f.slide = t < 1.0 ? 0 : min(1, (t - 1.0) / learning.markerSlide)
            return f
        case .repeatStage:
            let laps = learning.repeatLaps.count
            if reduceMotion { return LearningFrame(lap: laps - 1, badge: 3) }
            let lapLength = learning.repeatBadge * 4
            let run = lapLength * Double(laps)
            let t = time.truncatingRemainder(dividingBy: run + 0.8)
            if t >= run { return LearningFrame(lap: laps - 1, badge: 3) }
            let lap = Int(t / lapLength)
            let badge = min(3, Int((t - Double(lap) * lapLength) / learning.repeatBadge))
            return LearningFrame(lap: lap, badge: badge)
        }
    }
}
