import Foundation
import Testing
@testable import AI_RPG

/// Developer smoke tests for spec 001 (QA owns the full blind suite).
struct NeuralNetworkDevTests {
    private func close(_ a: Double, _ b: Double, _ tol: Double = 1e-9) -> Bool { abs(a - b) <= tol }

    private func workedNet() -> NeuralNetwork {
        var n = NeuralNetwork(inputCount: 2, hiddenCount: 1, outputCount: 1, seed: 0)
        n.hiddenWeights = [[1, -1]]
        n.hiddenBiases = [0.5]
        n.outputWeights = [[2]]
        n.outputBiases = [-1]
        return n
    }

    @Test func generatorKnownValues() {
        var g = SeededGenerator(seed: 0)
        #expect(g.next() == 0xE220A8397B1DCDAF)
        #expect(g.next() == 0x6E789E6AA1B965F4)
        #expect(g.next() == 0x06C45D188009454F)
        var g42 = SeededGenerator(seed: 42)
        #expect(g42.next() == 0xBDD732262FEB6E95)
        var g7 = SeededGenerator(seed: 7)
        #expect(close(g7.nextUnit(), -0.22034050321745702, 1e-12))
        #expect(close(g7.nextUnit(), -0.9664234109436878, 1e-12))
    }

    @Test func workedExampleAndTrainStep() {
        var n = workedNet()
        let ex = [TrainingExample(input: [1, 0.5], target: [1])]
        #expect(close(n.hiddenActivations(for: [1, 0.5])[0], 0.7310585786300049))
        #expect(close(n.predict([1, 0.5])[0], 0.6135163043587272))
        #expect(close(n.loss(on: ex), 0.14936964699653602))
        let after = n.trainStep(on: ex, learningRate: 0.5)
        #expect(close(n.hiddenWeights[0][0], 1.0360353158111089))
        #expect(close(n.hiddenWeights[0][1], -0.9819823420944456))
        #expect(close(n.hiddenBiases[0], 0.5360353158111089))
        #expect(close(n.outputWeights[0][0], 2.0669947299816145))
        #expect(close(n.outputBiases[0], -0.9083592861913176))
        #expect(close(after, 0.11996777021011286))
    }

    @Test func gradientCheckMultiOutput() {
        let net = NeuralNetwork(inputCount: 3, hiddenCount: 5, outputCount: 2, seed: 9)
        var g = SeededGenerator(seed: 3)
        let data = (0..<6).map { _ in
            TrainingExample(input: [g.nextUnit(), g.nextUnit(), g.nextUnit()],
                            target: [g.nextUnit() > 0 ? 1 : 0, g.nextUnit() > 0 ? 1 : 0])
        }
        let eta = 0.3, eps = 1e-5
        var stepped = net
        stepped.trainStep(on: data, learningRate: eta)
        func check(_ get: (NeuralNetwork) -> Double, _ set: (inout NeuralNetwork, Double) -> Void) {
            var plus = net, minus = net
            set(&plus, get(net) + eps)
            set(&minus, get(net) - eps)
            let slope = (plus.loss(on: data) - minus.loss(on: data)) / (2 * eps)
            let expected = -eta * slope
            let actual = get(stepped) - get(net)
            #expect(abs(actual - expected) <= max(1e-6, 1e-6 * abs(expected)))
        }
        for j in 0..<5 {
            for i in 0..<3 { check({ $0.hiddenWeights[j][i] }, { $0.hiddenWeights[j][i] = $1 }) }
            check({ $0.hiddenBiases[j] }, { $0.hiddenBiases[j] = $1 })
        }
        for k in 0..<2 {
            for j in 0..<5 { check({ $0.outputWeights[k][j] }, { $0.outputWeights[k][j] = $1 }) }
            check({ $0.outputBiases[k] }, { $0.outputBiases[k] = $1 })
        }
    }

    @Test(arguments: 1...5 as ClosedRange<UInt64>)
    func learnsXOR(seed: UInt64) {
        let xor = [
            TrainingExample(input: [0, 0], target: [0]),
            TrainingExample(input: [0, 1], target: [1]),
            TrainingExample(input: [1, 0], target: [1]),
            TrainingExample(input: [1, 1], target: [0]),
        ]
        var n = NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: seed)
        let loss = n.train(on: xor, learningRate: 2.0, epochs: 10_000)
        #expect(loss < 0.01)
        #expect(n.accuracy(on: xor) == 1.0)
    }

    @Test func learnsApplesAndIsFast() {
        var data: [TrainingExample] = []
        for a in 0...5 {
            for b in 0...5 {
                let r = Double(a) * 0.2, s = Double(b) * 0.2
                if abs(r + s - 1.0) < 0.1 { continue }
                data.append(TrainingExample(input: [r, s], target: [r + s > 1.0 ? 1 : 0]))
            }
        }
        #expect(data.count >= 20)
        var n = NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 1)
        let clock = ContinuousClock()
        let elapsed = clock.measure { n.train(on: Array(data.prefix(20)), learningRate: 2.0, epochs: 1_000) }
        #expect(elapsed < .seconds(1))
        var m = NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 1)
        m.train(on: data, learningRate: 2.0, epochs: 2_000)
        #expect(m.accuracy(on: data) == 1.0)
    }

    @Test func edgeCases() {
        var n = NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 1)
        let before = n
        n.train(on: [TrainingExample(input: [1, 1], target: [1])], learningRate: 1, epochs: 0)
        #expect(n == before)
        #expect(n.loss(on: []) == 0)
        #expect(n.accuracy(on: []) == 0)
        #expect(NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 2) != before)
    }
}
