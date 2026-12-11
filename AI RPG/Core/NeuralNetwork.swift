import Foundation

/// One labelled example: what the network sees and the right answer.
nonisolated struct TrainingExample: Equatable, Sendable {
    var input: [Double]
    var target: [Double]

    init(input: [Double], target: [Double]) {
        self.input = input
        self.target = target
    }
}

/// A tiny multilayer perceptron (one hidden layer, sigmoid everywhere)
/// trained with full-batch gradient descent on mean squared error.
nonisolated struct NeuralNetwork: Equatable, Sendable {
    let inputCount: Int
    let hiddenCount: Int
    let outputCount: Int

    /// hiddenWeights[j][i]: weight from input i to hidden neuron j. Size hiddenCount × inputCount.
    var hiddenWeights: [[Double]]
    /// Size hiddenCount.
    var hiddenBiases: [Double]
    /// outputWeights[k][j]: weight from hidden neuron j to output k. Size outputCount × hiddenCount.
    var outputWeights: [[Double]]
    /// Size outputCount.
    var outputBiases: [Double]

    /// Random weights from SeededGenerator(seed:), biases all 0.
    init(inputCount: Int, hiddenCount: Int, outputCount: Int, seed: UInt64) {
        precondition(inputCount > 0 && hiddenCount > 0 && outputCount > 0, "Layer sizes must be positive")
        self.inputCount = inputCount
        self.hiddenCount = hiddenCount
        self.outputCount = outputCount
        var g = SeededGenerator(seed: seed)
        var hw: [[Double]] = []
        hw.reserveCapacity(hiddenCount)
        for _ in 0..<hiddenCount {
            var row: [Double] = []
            row.reserveCapacity(inputCount)
            for _ in 0..<inputCount { row.append(g.nextUnit()) }
            hw.append(row)
        }
        var ow: [[Double]] = []
        ow.reserveCapacity(outputCount)
        for _ in 0..<outputCount {
            var row: [Double] = []
            row.reserveCapacity(hiddenCount)
            for _ in 0..<hiddenCount { row.append(g.nextUnit()) }
            ow.append(row)
        }
        hiddenWeights = hw
        hiddenBiases = Array(repeating: 0, count: hiddenCount)
        outputWeights = ow
        outputBiases = Array(repeating: 0, count: outputCount)
    }

    // MARK: - Forward pass

    @inline(__always)
    private static func sigmoid(_ z: Double) -> Double {
        1 / (1 + exp(-z))
    }

    /// Activations of the hidden layer for one input (for the brain visualisation).
    func hiddenActivations(for input: [Double]) -> [Double] {
        precondition(input.count == inputCount, "Input length must equal inputCount")
        var h = [Double](repeating: 0, count: hiddenCount)
        for j in 0..<hiddenCount {
            let w = hiddenWeights[j]
            var z = hiddenBiases[j]
            for i in 0..<inputCount { z += w[i] * input[i] }
            h[j] = Self.sigmoid(z)
        }
        return h
    }

    private func outputs(fromHidden h: [Double]) -> [Double] {
        var y = [Double](repeating: 0, count: outputCount)
        for k in 0..<outputCount {
            let w = outputWeights[k]
            var z = outputBiases[k]
            for j in 0..<hiddenCount { z += w[j] * h[j] }
            y[k] = Self.sigmoid(z)
        }
        return y
    }

    /// Output values, each in (0, 1).
    func predict(_ input: [Double]) -> [Double] {
        outputs(fromHidden: hiddenActivations(for: input))
    }

    // MARK: - Metrics

    /// Mean squared error (the "oops meter").
    func loss(on examples: [TrainingExample]) -> Double {
        guard !examples.isEmpty else { return 0 }
        var sum = 0.0
        for example in examples {
            precondition(example.target.count == outputCount, "Target length must equal outputCount")
            let y = predict(example.input)
            for k in 0..<outputCount {
                let d = y[k] - example.target[k]
                sum += d * d
            }
        }
        return sum / Double(examples.count * outputCount)
    }

    /// Fraction (0...1) of examples where every output, thresholded at 0.5,
    /// matches its target thresholded at 0.5.
    func accuracy(on examples: [TrainingExample]) -> Double {
        guard !examples.isEmpty else { return 0 }
        var correct = 0
        for example in examples {
            precondition(example.target.count == outputCount, "Target length must equal outputCount")
            let y = predict(example.input)
            var allMatch = true
            for k in 0..<outputCount where (y[k] >= 0.5) != (example.target[k] >= 0.5) {
                allMatch = false
                break
            }
            if allMatch { correct += 1 }
        }
        return Double(correct) / Double(examples.count)
    }

    // MARK: - Training

    /// One full-batch gradient descent step on all examples. Returns the loss AFTER the step.
    @discardableResult
    mutating func trainStep(on examples: [TrainingExample], learningRate: Double) -> Double {
        guard !examples.isEmpty else { return 0 }

        var gradHW = [[Double]](repeating: [Double](repeating: 0, count: inputCount), count: hiddenCount)
        var gradHB = [Double](repeating: 0, count: hiddenCount)
        var gradOW = [[Double]](repeating: [Double](repeating: 0, count: hiddenCount), count: outputCount)
        var gradOB = [Double](repeating: 0, count: outputCount)
        var deltaOut = [Double](repeating: 0, count: outputCount)

        let scale = 2 / Double(examples.count * outputCount)

        for example in examples {
            let x = example.input
            let t = example.target
            precondition(t.count == outputCount, "Target length must equal outputCount")
            let h = hiddenActivations(for: x)
            let y = outputs(fromHidden: h)

            for k in 0..<outputCount {
                let yk = y[k]
                let dk = scale * (yk - t[k]) * yk * (1 - yk)
                deltaOut[k] = dk
                gradOB[k] += dk
                for j in 0..<hiddenCount { gradOW[k][j] += dk * h[j] }
            }
            for j in 0..<hiddenCount {
                var back = 0.0
                for k in 0..<outputCount { back += deltaOut[k] * outputWeights[k][j] }
                let hj = h[j]
                let dj = back * hj * (1 - hj)
                gradHB[j] += dj
                for i in 0..<inputCount { gradHW[j][i] += dj * x[i] }
            }
        }

        for j in 0..<hiddenCount {
            for i in 0..<inputCount { hiddenWeights[j][i] -= learningRate * gradHW[j][i] }
            hiddenBiases[j] -= learningRate * gradHB[j]
        }
        for k in 0..<outputCount {
            for j in 0..<hiddenCount { outputWeights[k][j] -= learningRate * gradOW[k][j] }
            outputBiases[k] -= learningRate * gradOB[k]
        }

        return loss(on: examples)
    }

    /// Calls trainStep `epochs` times. Returns the loss after the last step.
    @discardableResult
    mutating func train(on examples: [TrainingExample], learningRate: Double, epochs: Int) -> Double {
        var current = loss(on: examples)
        for _ in 0..<max(0, epochs) {
            current = trainStep(on: examples, learningRate: learningRate)
        }
        return current
    }
}
