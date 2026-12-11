import Testing
@testable import AI_RPG

/// Developer smoke tests for spec 004 (QA owns the full blind suite).
@MainActor
struct TrainDevTests {
    private func truthfulExamples(seed: UInt64 = Orchard.defaultTeachingSeed) -> [TrainingExample] {
        var teaching = TeachingSession(apples: Orchard.teachingBatch(seed: seed))
        for _ in 0..<6 { teaching.label(ripe: teaching.currentApple!.isRipe) }
        return teaching.examples
    }

    @Test func newSessionStartsAtZero() {
        let net = GameFlow.freshBrain()
        let examples = truthfulExamples()
        let s = TrainingSession(network: net, examples: examples)
        #expect(s.stepCount == 0)
        #expect(s.lossHistory == [net.loss(on: examples)])
        #expect(s.network == net)
    }

    @Test func tickMatchesTenManualSteps() {
        var net = GameFlow.freshBrain()
        let examples = truthfulExamples()
        var s = TrainingSession(network: net, examples: examples)
        s.tick()
        for _ in 0..<10 { _ = net.trainStep(on: examples, learningRate: 2.0) }
        #expect(s.network == net)
        #expect(s.stepCount == 10)
        #expect(s.lossHistory.count == 2)
        #expect(s.lossHistory.last == s.currentLoss)
    }

    @Test func roundTrainsPipToAgree() {
        for seed: UInt64 in [Orchard.defaultTeachingSeed, 1, 7, 99, 12345] {
            var s = TrainingSession(network: GameFlow().brain, examples: truthfulExamples(seed: seed))
            s.trainRound()
            #expect(s.stepCount == 300)
            #expect(s.lossHistory.count == 31)
            #expect(s.accuracy == 1.0)
            #expect(s.currentLoss < 0.05)
            #expect(s.currentLoss < s.lossHistory[0])
            #expect(s.agreements.allSatisfy { $0 })
        }
    }

    @Test func oopsPercentFormula() {
        // A network with zero weights predicts 0.5 for everything: loss 0.25 → 100%.
        var net = GameFlow.freshBrain()
        net.hiddenWeights = net.hiddenWeights.map { $0.map { _ in 0 } }
        net.outputWeights = net.outputWeights.map { $0.map { _ in 0 } }
        let s = TrainingSession(network: net, examples: truthfulExamples())
        #expect(abs(s.currentLoss - 0.25) < 1e-12)
        #expect(s.oopsPercent == 100)
        let none = TrainingSession(network: net, examples: [])
        #expect(none.oopsPercent == 0)
    }

    @Test func brainVisualSteps() {
        #expect(BrainVisual.thickness(forWeight: 0.1) == 1)
        #expect(BrainVisual.thickness(forWeight: -0.49) == 1)
        #expect(BrainVisual.thickness(forWeight: 0.5) == 2)
        #expect(BrainVisual.thickness(forWeight: -1.9) == 2)
        #expect(BrainVisual.thickness(forWeight: 2.0) == 3)
        #expect(BrainVisual.thickness(forWeight: -5) == 3)
        #expect(BrainVisual.isPositive(0))
        #expect(BrainVisual.isPositive(0.3))
        #expect(!BrainVisual.isPositive(-0.3))
    }

    @Test func gameFlowTraining() {
        let flow = GameFlow(stage: .teach)
        flow.teaching.label(ripe: true)
        flow.teaching.label(ripe: true)
        flow.advance()
        #expect(flow.stage == .train)
        #expect(flow.teaching.labelled.count == 6)
        #expect(flow.training?.examples.count == 6)
        #expect(flow.training?.network == flow.brain)
        flow.trainRound()
        #expect(flow.brain == flow.training!.network)
        #expect(flow.training!.stepCount == 300)
        flow.restart()
        #expect(flow.training == nil)

        let eight = GameFlow(stage: .teach)
        for _ in 0..<8 { eight.teaching.label(ripe: false) }
        eight.advance()
        #expect(eight.training?.examples.count == 8)

        #expect(GameFlow(stage: .train).training?.examples.count == 6)
    }
}
