//
//  NeuralNetworkTests.swift
//  AI RPGTests
//
//  Spec 001 · Neural network core. Acceptance criteria 4–16.
//  Written blind from docs/specs/001-neural-network-core.md.
//

import Foundation
import Testing
@testable import AI_RPG

// MARK: - Helpers

/// Read/write access to every weight and bias of a network, in a fixed order.
private struct Parameter: CustomStringConvertible {
    let description: String
    let get: (NeuralNetwork) -> Double
    let set: (inout NeuralNetwork, Double) -> Void
}

private func allParameters(of net: NeuralNetwork) -> [Parameter] {
    var params: [Parameter] = []
    for j in 0..<net.hiddenCount {
        for i in 0..<net.inputCount {
            params.append(Parameter(description: "hiddenWeights[\(j)][\(i)]",
                                    get: { $0.hiddenWeights[j][i] },
                                    set: { $0.hiddenWeights[j][i] = $1 }))
        }
        params.append(Parameter(description: "hiddenBiases[\(j)]",
                                get: { $0.hiddenBiases[j] },
                                set: { $0.hiddenBiases[j] = $1 }))
    }
    for k in 0..<net.outputCount {
        for j in 0..<net.hiddenCount {
            params.append(Parameter(description: "outputWeights[\(k)][\(j)]",
                                    get: { $0.outputWeights[k][j] },
                                    set: { $0.outputWeights[k][j] = $1 }))
        }
        params.append(Parameter(description: "outputBiases[\(k)]",
                                get: { $0.outputBiases[k] },
                                set: { $0.outputBiases[k] = $1 }))
    }
    return params
}

private func isClose(_ a: Double, _ b: Double, tolerance: Double) -> Bool {
    abs(a - b) <= tolerance
}

private func isCloseRelOrAbs(_ a: Double, _ b: Double, tolerance: Double) -> Bool {
    let diff = abs(a - b)
    return diff <= tolerance || diff <= tolerance * max(abs(a), abs(b))
}

private let xorExamples: [TrainingExample] = [
    TrainingExample(input: [0, 0], target: [0]),
    TrainingExample(input: [0, 1], target: [1]),
    TrainingExample(input: [1, 0], target: [1]),
    TrainingExample(input: [1, 1], target: [0]),
]

/// 6×6 grid in steps of 0.2, minus the points on the line redness + size = 1.
/// Target [1] (ripe) when redness + size > 1. 30 examples, all ≥ 0.2 (in sum) from the line.
private let tomatoExamples: [TrainingExample] = {
    var out: [TrainingExample] = []
    for i in 0...5 {
        for j in 0...5 where i + j != 5 {
            let redness = Double(i) * 0.2
            let size = Double(j) * 0.2
            out.append(TrainingExample(input: [redness, size], target: [i + j > 5 ? 1 : 0]))
        }
    }
    return out
}()

/// A deterministic small random dataset for the given sizes.
private func randomDataset(inputs: Int, outputs: Int, count: Int, seed: UInt64) -> [TrainingExample] {
    var g = SeededGenerator(seed: seed)
    return (0..<count).map { _ in
        let x = (0..<inputs).map { _ in (g.nextUnit() + 1) / 2 }
        let t = (0..<outputs).map { _ in g.nextUnit() > 0 ? 1.0 : 0.0 }
        return TrainingExample(input: x, target: t)
    }
}

private func workedExampleNetwork() -> NeuralNetwork {
    var net = NeuralNetwork(inputCount: 2, hiddenCount: 1, outputCount: 1, seed: 0)
    net.hiddenWeights = [[1, -1]]
    net.hiddenBiases = [0.5]
    net.outputWeights = [[2]]
    net.outputBiases = [-1]
    return net
}

// MARK: - Construction (AC4, AC5)

@MainActor
@Suite("Spec 001 · NeuralNetwork construction")
struct NeuralNetworkConstructionTests {

    @Test("AC4: 2-4-1 net has documented shapes, zero biases, weights in [-1, 1)",
          arguments: [UInt64(0), 1, 2, 3, 42, 777, .max])
    func shapesAndRanges(seed: UInt64) {
        let net = NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: seed)
        #expect(net.inputCount == 2)
        #expect(net.hiddenCount == 4)
        #expect(net.outputCount == 1)

        #expect(net.hiddenWeights.count == 4)
        #expect(net.hiddenWeights.allSatisfy { $0.count == 2 })
        #expect(net.hiddenBiases.count == 4)
        #expect(net.outputWeights.count == 1)
        #expect(net.outputWeights.allSatisfy { $0.count == 4 })
        #expect(net.outputBiases.count == 1)

        #expect(net.hiddenBiases.allSatisfy { $0 == 0 })
        #expect(net.outputBiases.allSatisfy { $0 == 0 })

        let weights = net.hiddenWeights.flatMap { $0 } + net.outputWeights.flatMap { $0 }
        #expect(weights.allSatisfy { $0 >= -1 && $0 < 1 })
        // Weights are random, not all identical.
        #expect(Set(weights).count > 1)
    }

    @Test("Initialisation: weights come from SeededGenerator in documented order")
    func initialisationOrder() {
        let seed: UInt64 = 7
        let net = NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: seed)
        var g = SeededGenerator(seed: seed)
        var expectedHidden: [[Double]] = []
        for _ in 0..<4 {
            expectedHidden.append((0..<2).map { _ in g.nextUnit() })
        }
        var expectedOutput: [[Double]] = []
        for _ in 0..<1 {
            expectedOutput.append((0..<4).map { _ in g.nextUnit() })
        }
        #expect(net.hiddenWeights == expectedHidden)
        #expect(net.outputWeights == expectedOutput)
        // Cross-check with AC3's known values for seed 7.
        #expect(isClose(net.hiddenWeights[0][0], -0.22034050321745702, tolerance: 1e-12))
        #expect(isClose(net.hiddenWeights[0][1], -0.9664234109436878, tolerance: 1e-12))
    }

    @Test("Initialisation: other sizes have documented shapes")
    func otherShapes() {
        let net = NeuralNetwork(inputCount: 3, hiddenCount: 5, outputCount: 2, seed: 9)
        #expect(net.hiddenWeights.count == 5)
        #expect(net.hiddenWeights.allSatisfy { $0.count == 3 })
        #expect(net.hiddenBiases == Array(repeating: 0, count: 5))
        #expect(net.outputWeights.count == 2)
        #expect(net.outputWeights.allSatisfy { $0.count == 5 })
        #expect(net.outputBiases == [0, 0])
    }

    @Test("AC5: same sizes and seed are ==; seeds 1 and 2 are !=")
    func equality() {
        let a = NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 1)
        let b = NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 1)
        let c = NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 2)
        #expect(a == b)
        #expect(a != c)
    }
}

// MARK: - Forward pass and loss (AC6, AC7, AC13, AC14)

@MainActor
@Suite("Spec 001 · NeuralNetwork forward pass")
struct NeuralNetworkForwardTests {

    @Test("AC6: all-zero 2-1-1 net predicts [0.5] for any input",
          arguments: [[0.0, 0.0], [1, 1], [0.3, 0.9], [-5, 12], [100, -100]])
    func zeroNetPredictsHalf(input: [Double]) {
        var net = NeuralNetwork(inputCount: 2, hiddenCount: 1, outputCount: 1, seed: 3)
        net.hiddenWeights = [[0, 0]]
        net.hiddenBiases = [0]
        net.outputWeights = [[0]]
        net.outputBiases = [0]
        #expect(net.predict(input) == [0.5])
    }

    @Test("AC7: worked example activations, prediction and loss")
    func workedExample() {
        let net = workedExampleNetwork()
        let input: [Double] = [1, 0.5]

        let h = net.hiddenActivations(for: input)
        #expect(h.count == 1)
        #expect(isClose(h[0], 0.7310585786300049, tolerance: 1e-9))

        let y = net.predict(input)
        #expect(y.count == 1)
        #expect(isClose(y[0], 0.6135163043587272, tolerance: 1e-9))

        let loss = net.loss(on: [TrainingExample(input: input, target: [1])])
        #expect(isClose(loss, 0.14936964699653602, tolerance: 1e-9))
    }

    @Test("Loss is the mean over examples and outputs of squared errors")
    func lossIsMean() {
        let net = workedExampleNetwork()
        let y = net.predict([1, 0.5])[0]
        let examples = [
            TrainingExample(input: [1, 0.5], target: [1]),
            TrainingExample(input: [1, 0.5], target: [0]),
        ]
        let expected = ((y - 1) * (y - 1) + y * y) / 2
        #expect(isClose(net.loss(on: examples), expected, tolerance: 1e-12))
    }

    @Test("Outputs are strictly inside (0, 1) and hidden layer has hiddenCount values")
    func outputRange() {
        let net = NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 11)
        for x in stride(from: 0.0, through: 1.0, by: 0.25) {
            for s in stride(from: 0.0, through: 1.0, by: 0.25) {
                let y = net.predict([x, s])
                #expect(y.count == 1)
                #expect(y[0] > 0 && y[0] < 1)
                let h = net.hiddenActivations(for: [x, s])
                #expect(h.count == 4)
                #expect(h.allSatisfy { $0 > 0 && $0 < 1 })
            }
        }
    }

    @Test("AC13: empty dataset gives loss 0 and accuracy 0")
    func emptyDataset() {
        let net = NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 1)
        #expect(net.loss(on: []) == 0)
        #expect(net.accuracy(on: []) == 0)
    }

    @Test("Accuracy thresholds outputs and targets at 0.5")
    func accuracyThreshold() {
        let net = workedExampleNetwork() // predicts ≈ 0.6135 for [1, 0.5]
        #expect(net.accuracy(on: [TrainingExample(input: [1, 0.5], target: [1])]) == 1)
        #expect(net.accuracy(on: [TrainingExample(input: [1, 0.5], target: [0.9])]) == 1)
        #expect(net.accuracy(on: [TrainingExample(input: [1, 0.5], target: [0])]) == 0)
        #expect(net.accuracy(on: [TrainingExample(input: [1, 0.5], target: [0.2])]) == 0)
        let mixed = [
            TrainingExample(input: [1, 0.5], target: [1]),
            TrainingExample(input: [1, 0.5], target: [0]),
            TrainingExample(input: [1, 0.5], target: [1]),
            TrainingExample(input: [1, 0.5], target: [1]),
        ]
        #expect(isClose(net.accuracy(on: mixed), 0.75, tolerance: 1e-12))
    }

    @Test("Accuracy needs every output to match (multi-output)")
    func accuracyAllOutputs() {
        var net = NeuralNetwork(inputCount: 1, hiddenCount: 1, outputCount: 2, seed: 0)
        net.hiddenWeights = [[0]]
        net.hiddenBiases = [0]
        net.outputWeights = [[0], [0]]
        net.outputBiases = [3, -3] // outputs ≈ [0.95, 0.05]
        #expect(net.accuracy(on: [TrainingExample(input: [0], target: [1, 0])]) == 1)
        #expect(net.accuracy(on: [TrainingExample(input: [0], target: [1, 1])]) == 0)
        #expect(net.accuracy(on: [TrainingExample(input: [0], target: [0, 0])]) == 0)
    }

    @Test("AC14: predict and hiddenActivations leave the network unchanged")
    func forwardIsPure() {
        let net = NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 5)
        let before = net
        let first = net.predict([0.2, 0.8])
        _ = net.hiddenActivations(for: [0.2, 0.8])
        _ = net.loss(on: xorExamples)
        _ = net.accuracy(on: xorExamples)
        let second = net.predict([0.2, 0.8])
        #expect(net == before)
        #expect(first == second)
    }
}

// MARK: - Training (AC8–AC13, AC15, AC16)

@MainActor
@Suite("Spec 001 · NeuralNetwork training")
struct NeuralNetworkTrainingTests {

    @Test("AC8: worked example after one trainStep(learningRate: 0.5)")
    func workedExampleTrainStep() {
        var net = workedExampleNetwork()
        let returned = net.trainStep(on: [TrainingExample(input: [1, 0.5], target: [1])],
                                     learningRate: 0.5)
        #expect(isClose(net.hiddenWeights[0][0], 1.0360353158111089, tolerance: 1e-9))
        #expect(isClose(net.hiddenWeights[0][1], -0.9819823420944456, tolerance: 1e-9))
        #expect(isClose(net.hiddenBiases[0], 0.5360353158111089, tolerance: 1e-9))
        #expect(isClose(net.outputWeights[0][0], 2.0669947299816145, tolerance: 1e-9))
        #expect(isClose(net.outputBiases[0], -0.9083592861913176, tolerance: 1e-9))
        #expect(isClose(returned, 0.11996777021011286, tolerance: 1e-9))
    }

    @Test("trainStep returns the loss AFTER the step")
    func trainStepReturnsLossAfter() {
        var net = NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 3)
        let returned = net.trainStep(on: xorExamples, learningRate: 0.7)
        #expect(isClose(returned, net.loss(on: xorExamples), tolerance: 1e-12))
    }

    @Test("train(epochs:) equals repeated trainStep and returns the final loss")
    func trainEqualsRepeatedSteps() {
        var a = NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 4)
        var b = a
        let returned = a.train(on: tomatoExamples, learningRate: 1.0, epochs: 25)
        var last = 0.0
        for _ in 0..<25 { last = b.trainStep(on: tomatoExamples, learningRate: 1.0) }
        #expect(a == b)
        #expect(returned == last)
        #expect(isClose(returned, a.loss(on: tomatoExamples), tolerance: 1e-12))
    }

    @Test("Training is deterministic for the same seed")
    func trainingDeterministic() {
        var a = NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 8)
        var b = NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 8)
        let la = a.train(on: xorExamples, learningRate: 2.0, epochs: 200)
        let lb = b.train(on: xorExamples, learningRate: 2.0, epochs: 200)
        #expect(a == b)
        #expect(la == lb)
    }

    @Test("AC9: trainStep update equals −η × finite-difference slope (2-4-1)",
          arguments: [UInt64(1), 2, 3])
    func gradientCheck241(seed: UInt64) {
        let net = NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: seed)
        checkGradient(net: net,
                      examples: randomDataset(inputs: 2, outputs: 1, count: 6, seed: seed + 100),
                      learningRate: 0.3)
    }

    @Test("AC9: gradient check on XOR and tomatoes")
    func gradientCheckKnownSets() {
        checkGradient(net: NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 1),
                      examples: xorExamples, learningRate: 0.5)
        checkGradient(net: NeuralNetwork(inputCount: 2, hiddenCount: 3, outputCount: 1, seed: 6),
                      examples: tomatoExamples, learningRate: 2.0)
    }

    @Test("AC9: gradient check with non-zero biases and odd sizes")
    func gradientCheckNonZeroBiases() {
        var net = NeuralNetwork(inputCount: 4, hiddenCount: 3, outputCount: 3, seed: 21)
        net.hiddenBiases = [0.3, -0.7, 0.1]
        net.outputBiases = [-0.2, 0.5, 0.05]
        checkGradient(net: net,
                      examples: randomDataset(inputs: 4, outputs: 3, count: 5, seed: 77),
                      learningRate: 0.1)
    }

    @Test("AC16: 3-5-2 net has outputs of length 2 and passes the gradient check",
          arguments: [UInt64(1), 2, 3])
    func multiOutput(seed: UInt64) {
        let net = NeuralNetwork(inputCount: 3, hiddenCount: 5, outputCount: 2, seed: seed)
        #expect(net.predict([0.1, 0.5, 0.9]).count == 2)
        #expect(net.predict([0.1, 0.5, 0.9]).allSatisfy { $0 > 0 && $0 < 1 })
        #expect(net.hiddenActivations(for: [0.1, 0.5, 0.9]).count == 5)
        checkGradient(net: net,
                      examples: randomDataset(inputs: 3, outputs: 2, count: 7, seed: seed + 50),
                      learningRate: 0.4)
    }

    @Test("AC10: small learning rate never increases the loss over 100 steps",
          arguments: [UInt64(1), 2, 3, 4, 5])
    func lossNeverIncreases(seed: UInt64) {
        for examples in [xorExamples, tomatoExamples] {
            var net = NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: seed)
            var previous = net.loss(on: examples)
            for step in 0..<100 {
                let current = net.trainStep(on: examples, learningRate: 0.1)
                #expect(current <= previous + 1e-15, "loss went up at step \(step): \(previous) → \(current)")
                previous = current
            }
        }
    }

    @Test("Training lowers the loss (the oops meter goes down)")
    func trainingLowersLoss() {
        var net = NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 1)
        let start = net.loss(on: tomatoExamples)
        let end = net.train(on: tomatoExamples, learningRate: 2.0, epochs: 200)
        #expect(end < start)
    }

    @Test("AC11: XOR is learned (loss < 0.01, accuracy 1) for seeds 1…5",
          arguments: [UInt64(1), 2, 3, 4, 5])
    func learnsXOR(seed: UInt64) {
        var net = NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: seed)
        let loss = net.train(on: xorExamples, learningRate: 2.0, epochs: 10_000)
        #expect(loss < 0.01)
        #expect(net.loss(on: xorExamples) < 0.01)
        #expect(net.accuracy(on: xorExamples) == 1.0)
    }

    @Test("AC12: linearly separable tomatoes are sorted perfectly (seed 1)")
    func learnsTomatoes() {
        #expect(tomatoExamples.count >= 20)
        var net = NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 1)
        net.train(on: tomatoExamples, learningRate: 2.0, epochs: 2_000)
        #expect(net.accuracy(on: tomatoExamples) == 1.0)
        // A clearly ripe and a clearly unripe tomato Wally never saw.
        #expect(net.predict([0.95, 0.9])[0] > 0.5)
        #expect(net.predict([0.05, 0.1])[0] < 0.5)
    }

    @Test("AC13: train with 0 epochs leaves the network unchanged and returns current loss")
    func zeroEpochs() {
        var net = NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 2)
        let before = net
        let returned = net.train(on: xorExamples, learningRate: 2.0, epochs: 0)
        #expect(net == before)
        #expect(isClose(returned, before.loss(on: xorExamples), tolerance: 1e-12))
    }

    @Test("Value semantics: training a copy leaves the original unchanged")
    func valueSemantics() {
        let original = NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 1)
        var copy = original
        copy.train(on: xorExamples, learningRate: 2.0, epochs: 10)
        #expect(copy != original)
        #expect(original == NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 1))
    }

    @Test("AC15: 2-4-1 on 20 examples for 1_000 epochs takes under 1 second")
    func speed() {
        let examples = Array(tomatoExamples.prefix(20))
        #expect(examples.count == 20)
        var net = NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 1)
        let clock = ContinuousClock()
        let elapsed = clock.measure {
            net.train(on: examples, learningRate: 2.0, epochs: 1_000)
        }
        #expect(elapsed < .seconds(1), "took \(elapsed)")
    }

    @Test("Network can be used off the main actor (nonisolated + Sendable)")
    func usableOffMainActor() async {
        let net = NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 1)
        let examples = xorExamples
        let trained = await Task.detached { () -> NeuralNetwork in
            var n = net
            n.train(on: examples, learningRate: 2.0, epochs: 10)
            return n
        }.value
        var expected = net
        expected.train(on: examples, learningRate: 2.0, epochs: 10)
        #expect(trained == expected)
    }

    // MARK: Gradient check helper

    private func checkGradient(net: NeuralNetwork,
                               examples: [TrainingExample],
                               learningRate: Double,
                               sourceLocation: SourceLocation = #_sourceLocation) {
        let step = 1e-5
        var trained = net
        trained.trainStep(on: examples, learningRate: learningRate)
        let params = allParameters(of: net)
        #expect(params.count == net.hiddenCount * (net.inputCount + 1) + net.outputCount * (net.hiddenCount + 1),
                sourceLocation: sourceLocation)
        for p in params {
            var plus = net
            p.set(&plus, p.get(net) + step)
            var minus = net
            p.set(&minus, p.get(net) - step)
            let slope = (plus.loss(on: examples) - minus.loss(on: examples)) / (2 * step)
            let expectedChange = -learningRate * slope
            let actualChange = p.get(trained) - p.get(net)
            #expect(isCloseRelOrAbs(actualChange, expectedChange, tolerance: 1e-6),
                    "\(p): change \(actualChange), expected \(expectedChange)",
                    sourceLocation: sourceLocation)
        }
    }
}
