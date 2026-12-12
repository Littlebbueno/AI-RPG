//
//  TrainingSessionTests.swift
//  AI RPGTests
//
//  Spec 004 · Train scene. Acceptance criteria 1–9.
//  Written blind from docs/specs/004-train-scene.md.
//

import Testing
@testable import AI_RPG

// MARK: - Helpers

private func wallyBrain() -> NeuralNetwork {
    NeuralNetwork(inputCount: 3, hiddenCount: 4, outputCount: 1, seed: 2026)
}

/// Examples from the first `count` tomatoes of a batch, labelled truthfully.
private func truthfulExamples(seed: UInt64 = TomatoField.defaultTeachingSeed, count: Int = 6) -> [TrainingExample] {
    var session = TeachingSession(tomatoes: TomatoField.teachingBatch(seed: seed))
    for _ in 0..<count {
        session.label(ripe: session.currentTomato!.isRipe)
    }
    return session.examples
}

/// A 2-1-1 network whose output is exactly 0.5 for every input.
private func constantHalfNetwork() -> NeuralNetwork {
    var net = NeuralNetwork(inputCount: 2, hiddenCount: 1, outputCount: 1, seed: 0)
    net.hiddenWeights = [[0, 0]]
    net.hiddenBiases = [0]
    net.outputWeights = [[0]]
    net.outputBiases = [0]
    return net
}

private func expectedOops(_ loss: Double) -> Int {
    Int((min(1, loss / 0.25) * 100).rounded())
}

// MARK: - TrainingSession

@MainActor
@Suite("Spec 004 · TrainingSession")
struct TrainingSessionTests {

    @Test("Constants: learning rate 2.0, 10 steps per tick, 30 ticks per round")
    func constants() {
        #expect(TrainingSession.learningRate == 2.0)
        #expect(TrainingSession.stepsPerTick == 10)
        #expect(TrainingSession.ticksPerRound == 30)
    }

    @Test("AC1: a new session starts at step 0 with the initial loss")
    func newSession() {
        let net = wallyBrain()
        let examples = truthfulExamples()
        let session = TrainingSession(network: net, examples: examples)
        #expect(session.network == net)
        #expect(session.examples == examples)
        #expect(session.stepCount == 0)
        #expect(session.lossHistory == [net.loss(on: examples)])
        #expect(session.currentLoss == net.loss(on: examples))
        #expect(session.accuracy == net.accuracy(on: examples))
    }

    @Test("AC2: tick() equals 10 manual trainSteps at learning rate 2.0")
    func tickMatchesManualSteps() {
        let net = wallyBrain()
        let examples = truthfulExamples()
        var session = TrainingSession(network: net, examples: examples)
        var manual = net
        for _ in 0..<10 { manual.trainStep(on: examples, learningRate: 2.0) }

        session.tick()
        #expect(session.network == manual)
        #expect(session.stepCount == 10)
        #expect(session.lossHistory.count == 2)
        #expect(session.lossHistory[0] == net.loss(on: examples))
        #expect(session.lossHistory[1] == session.currentLoss)
        #expect(session.currentLoss == manual.loss(on: examples))

        for _ in 0..<10 { manual.trainStep(on: examples, learningRate: 2.0) }
        session.tick()
        #expect(session.network == manual)
        #expect(session.stepCount == 20)
        #expect(session.lossHistory.count == 3)
        #expect(session.lossHistory.last == manual.loss(on: examples))
    }

    @Test("AC3: trainRound() adds 300 steps and 30 loss entries, same as 30 ticks")
    func trainRound() {
        let start = TrainingSession(network: wallyBrain(), examples: truthfulExamples())
        var round = start
        round.trainRound()
        #expect(round.stepCount == 300)
        #expect(round.lossHistory.count == 31)

        var ticks = start
        for _ in 0..<30 { ticks.tick() }
        #expect(round == ticks)

        round.trainRound()
        #expect(round.stepCount == 600)
        #expect(round.lossHistory.count == 61)
    }

    @Test("AC4: oopsPercent is 100 at loss 0.25, 50 at 0.125, 0 at 0")
    func oopsKnownLosses() {
        let net = constantHalfNetwork() // predicts 0.5 everywhere
        let lossQuarter = TrainingSession(network: net, examples: [TrainingExample(input: [0, 0], target: [0])])
        #expect(lossQuarter.currentLoss == 0.25)
        #expect(lossQuarter.oopsPercent == 100)

        let lossEighth = TrainingSession(network: net, examples: [
            TrainingExample(input: [0, 0], target: [0]),
            TrainingExample(input: [1, 1], target: [0.5]),
        ])
        #expect(lossEighth.currentLoss == 0.125)
        #expect(lossEighth.oopsPercent == 50)

        let lossZero = TrainingSession(network: net, examples: [TrainingExample(input: [0.3, 0.7], target: [0.5])])
        #expect(lossZero.currentLoss == 0)
        #expect(lossZero.oopsPercent == 0)
    }

    @Test("AC4: oopsPercent caps at 100 for losses above 0.25")
    func oopsCapped() {
        var net = constantHalfNetwork()
        net.outputBiases = [10] // predicts ≈ 1.0
        let session = TrainingSession(network: net, examples: [TrainingExample(input: [0, 0], target: [0])])
        #expect(session.currentLoss > 0.9)
        #expect(session.oopsPercent == 100)
    }

    @Test("AC4: oopsPercent follows the formula while training")
    func oopsFormulaWhileTraining() {
        var session = TrainingSession(network: wallyBrain(), examples: truthfulExamples(seed: 1, count: 8))
        #expect(session.oopsPercent == expectedOops(session.currentLoss))
        for _ in 0..<30 {
            session.tick()
            #expect(session.oopsPercent == expectedOops(session.currentLoss))
            #expect((0...100).contains(session.oopsPercent))
        }
    }

    @Test("AC5: agreements compare Wally's guess with each taught target, in order")
    func agreements() {
        // Mix correct and wrong labels so both true and false agreements can appear.
        var teaching = TeachingSession(tomatoes: TomatoField.teachingBatch(seed: 2))
        for i in 0..<10 {
            let truth = teaching.currentTomato!.isRipe
            teaching.label(ripe: i % 3 == 0 ? !truth : truth)
        }
        var session = TrainingSession(network: wallyBrain(), examples: teaching.examples)
        for _ in 0..<3 {
            let net = session.network
            let expected = session.examples.map { ex in
                (net.predict(ex.input)[0] >= 0.5) == (ex.target[0] >= 0.5)
            }
            #expect(session.agreements == expected)
            #expect(session.agreements.count == 10)
            session.trainRound()
        }
    }

    @Test("AC6: one round with 6 truthful tomatoes learns them all", arguments: [UInt64(1), 2, 3, 2026])
    func oneRoundLearns(seed: UInt64) {
        let brain = GameFlow().brain
        var session = TrainingSession(network: brain, examples: truthfulExamples(seed: seed))
        session.trainRound()
        #expect(session.accuracy == 1.0)
        #expect(session.currentLoss < 0.05)
        #expect(session.currentLoss < session.lossHistory[0])
        #expect(session.agreements == Array(repeating: true, count: 6))
    }

    @Test("Spec 011 AC5: seed-2026 batch, truthful, first 6…12 tomatoes: one round learns them all",
          arguments: Array(6...12))
    func oneRoundLearnsEveryPrefix(count: Int) {
        var session = TrainingSession(network: GameFlow().brain, examples: truthfulExamples(count: count))
        #expect(session.oopsPercent >= 95, "new network should start with a big oops (\(session.currentLoss))")
        session.trainRound()
        #expect(session.accuracy == 1.0, "accuracy after one round with \(count) tomatoes")
        #expect(session.currentLoss < 0.05, "loss after one round with \(count) tomatoes: \(session.currentLoss)")
    }

    @Test("Training a session does not change the network it was created from")
    func valueSemantics() {
        let net = wallyBrain()
        var session = TrainingSession(network: net, examples: truthfulExamples())
        session.trainRound()
        #expect(net == wallyBrain())
        #expect(session.network != net)
    }
}

// MARK: - BrainVisual

@MainActor
@Suite("Spec 004 · BrainVisual")
struct BrainVisualTests {

    @Test("AC7: thickness steps", arguments: [
        (0.1, 1), (-0.49, 1), (0.0, 1), (0.5, 2), (-0.5, 2), (-1.9, 2), (1.99, 2), (2.0, 3), (-2.0, 3), (-5.0, 3), (40.0, 3),
    ])
    func thickness(weight: Double, expected: Int) {
        #expect(BrainVisual.thickness(forWeight: weight) == expected)
    }

    @Test("AC7: sign → solid (true) or dashed (false)", arguments: [
        (0.0, true), (0.3, true), (7.0, true), (-0.3, false), (-0.0001, false), (-9.0, false),
    ])
    func isPositive(weight: Double, expected: Bool) {
        #expect(BrainVisual.isPositive(weight) == expected)
    }
}

// MARK: - GameFlow training

@MainActor
@Suite("Spec 004 · GameFlow training")
struct GameFlowTrainingTests {

    @Test("training is nil before the train stage")
    func nilAtStart() {
        #expect(GameFlow().training == nil)
    }

    @Test("AC8: beginTraining with 8 labels uses exactly those 8 examples")
    func beginWithEight() throws {
        let flow = GameFlow(stage: .teach)
        for i in 0..<8 { flow.teaching.label(ripe: i.isMultiple(of: 2)) } // some may be wrong: kept as taught
        let taught = flow.teaching.examples
        flow.beginTraining()
        let training = try #require(flow.training)
        #expect(training.examples == taught)
        #expect(training.examples.count == 8)
        #expect(training.network == flow.brain)
        #expect(training.stepCount == 0)
    }

    @Test("AC8: beginTraining with 2 labels tops up with truthful labels to exactly 6")
    func beginWithTwo() throws {
        let flow = GameFlow(stage: .teach)
        let batch = flow.teaching.tomatoes
        flow.teaching.label(ripe: !batch[0].isRipe) // wrong on purpose
        flow.teaching.label(ripe: batch[1].isRipe)
        flow.beginTraining()

        #expect(flow.teaching.labelled.count == 6)
        #expect(flow.teaching.labelled[0] == LabelledTomato(tomato: batch[0], saidRipe: !batch[0].isRipe))
        #expect(flow.teaching.labelled[1] == LabelledTomato(tomato: batch[1], saidRipe: batch[1].isRipe))
        for i in 2..<6 {
            #expect(flow.teaching.labelled[i] == LabelledTomato(tomato: batch[i], saidRipe: batch[i].isRipe))
        }
        let training = try #require(flow.training)
        #expect(training.examples == flow.teaching.examples)
        #expect(training.examples.count == 6)
        #expect(training.network == flow.brain)
    }

    @Test("AC8: beginTraining with no labels gives 6 truthful examples")
    func beginWithNone() {
        let flow = GameFlow(stage: .teach)
        flow.beginTraining()
        #expect(flow.teaching.labelled.count == 6)
        #expect(flow.teaching.mistakeCount == 0)
        #expect(flow.training?.examples.count == 6)
    }

    @Test("Advancing into .train begins training automatically")
    func advanceBeginsTraining() throws {
        let flow = GameFlow(stage: .teach)
        for _ in 0..<7 { flow.teaching.label(ripe: true) }
        flow.advance()
        #expect(flow.stage == .train)
        let training = try #require(flow.training)
        #expect(training.examples == flow.teaching.examples)
        #expect(training.examples.count == 7)
        #expect(training.network == flow.brain)
    }

    @Test("AC9: trainRound copies the trained network into brain and adds 300 steps")
    func flowTrainRound() {
        let flow = GameFlow(stage: .teach)
        flow.beginTraining()
        let before = flow.brain
        flow.trainRound()
        #expect(flow.training?.stepCount == 300)
        #expect(flow.brain == flow.training?.network)
        #expect(flow.brain != before)
        flow.trainRound()
        #expect(flow.training?.stepCount == 600)
        #expect(flow.brain == flow.training?.network)
    }

    @Test("AC9: restart sets training to nil")
    func restartClearsTraining() {
        let flow = GameFlow(stage: .teach)
        flow.beginTraining()
        flow.trainRound()
        flow.restart()
        #expect(flow.training == nil)
        #expect(flow.stage == .title)
        #expect(flow.brain == wallyBrain())
    }
}
