import Foundation

/// Wally's training run: the network plus the taught examples, stepped in ticks and rounds.
nonisolated struct TrainingSession: Equatable, Sendable {
    static let learningRate: Double = 2.0
    static let stepsPerTick = 10
    static let ticksPerRound = 30

    private(set) var network: NeuralNetwork
    let examples: [TrainingExample]
    /// Total gradient steps run so far (starts at 0).
    private(set) var stepCount: Int
    /// Starts as [loss of the initial network]; tick() appends the loss after its steps.
    private(set) var lossHistory: [Double]

    init(network: NeuralNetwork, examples: [TrainingExample]) {
        self.network = network
        self.examples = examples
        stepCount = 0
        lossHistory = [network.loss(on: examples)]
    }

    var currentLoss: Double { network.loss(on: examples) }

    /// How wrong Wally is, 0...100: loss 0.25 or more counts as fully wrong.
    var oopsPercent: Int { Int((min(1, currentLoss / 0.25) * 100).rounded()) }

    var accuracy: Double { network.accuracy(on: examples) }

    /// For each example, in order: does Wally's guess match the taught target?
    var agreements: [Bool] {
        examples.map { (network.predict($0.input)[0] >= 0.5) == ($0.target[0] >= 0.5) }
    }

    mutating func tick() {
        for _ in 0..<Self.stepsPerTick {
            _ = network.trainStep(on: examples, learningRate: Self.learningRate)
        }
        stepCount += Self.stepsPerTick
        lossHistory.append(currentLoss)
    }

    mutating func trainRound() {
        for _ in 0..<Self.ticksPerRound { tick() }
    }
}

/// How a weight is drawn: thickness step and solid (positive) or dashed (negative).
nonisolated enum BrainVisual {
    static func thickness(forWeight w: Double) -> Int {
        let m = abs(w)
        if m < 0.5 { return 1 }
        if m < 2.0 { return 2 }
        return 3
    }

    static func isPositive(_ w: Double) -> Bool { w >= 0 }
}
