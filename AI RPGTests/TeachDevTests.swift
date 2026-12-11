import Testing
@testable import AI_RPG

/// Developer smoke tests for spec 003 (QA owns the full blind suite).
@MainActor
struct TeachDevTests {
    @Test func appleBasics() {
        #expect(Apple(id: 0, redness: 0.8, size: 0.3).isRipe)
        #expect(!Apple(id: 0, redness: 0.5, size: 0.5).isRipe)
        #expect(Apple(id: 0, redness: 0.9, size: 0.2).spokenDescription == "Apple: red, small")
        #expect(Apple(id: 0, redness: 0.1, size: 0.9).spokenDescription == "Apple: green, big")
        #expect(Apple(id: 0, redness: 0.5, size: 0.5).spokenDescription == "Apple: orange, medium")
    }

    @Test(arguments: [1, 2, 2026] as [UInt64])
    func batch(seed: UInt64) {
        let apples = Orchard.teachingBatch(seed: seed)
        #expect(apples.map(\.id) == Array(0..<12))
        #expect(apples.count { $0.isRipe } == 6)
        #expect(apples.allSatisfy { (0...1).contains($0.redness) && (0...1).contains($0.size) })
        #expect(apples.allSatisfy { abs($0.redness + $0.size - 1) >= 0.15 })
        #expect(apples == Orchard.teachingBatch(seed: seed))
    }

    @Test func differentSeeds() {
        #expect(Orchard.teachingBatch(seed: 1) != Orchard.teachingBatch(seed: 2))
    }

    @Test func session() {
        let batch = Orchard.teachingBatch(seed: 2026)
        var s = TeachingSession(apples: batch)
        #expect(s.currentApple == batch[0] && !s.canTrain && !s.isFinished && s.examples.isEmpty)
        s.undo()
        #expect(s.labelled.isEmpty)
        s.label(ripe: true)
        #expect(s.labelled == [LabelledApple(apple: batch[0], saidRipe: true)])
        #expect(s.currentApple == batch[1])
        for _ in 1..<6 { s.label(ripe: false) }
        #expect(s.canTrain)
        for _ in 6..<12 { s.label(ripe: true) }
        #expect(s.isFinished && s.currentApple == nil)
        let full = s
        s.label(ripe: true)
        #expect(s == full)
        #expect(s.mistakeCount == s.labelled.count { $0.saidRipe != $0.apple.isRipe })
        #expect(s.examples.count == 12)
        #expect(s.examples[0] == TrainingExample(input: batch[0].features, target: [1]))
        #expect(s.examples[1].target == [0])
        s.undo()
        #expect(s.currentApple == batch[11])
    }

    @Test func flowState() {
        let flow = GameFlow()
        #expect(flow.teaching == TeachingSession(apples: Orchard.teachingBatch(seed: 2026)))
        #expect(flow.brain == NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 2026))
        flow.teaching.label(ripe: true)
        flow.brain.train(on: flow.teaching.examples, learningRate: 1, epochs: 3)
        flow.advance()
        flow.restart()
        #expect(flow.stage == .title)
        #expect(flow.teaching.labelled.isEmpty)
        #expect(flow.brain == NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 2026))
    }

    @Test func launchArgument() {
        #expect(GameStage.fromLaunchArguments(["app", "-startStage", "teach"]) == .teach)
        #expect(GameStage.fromLaunchArguments(["app", "-startStage", "wrapUp"]) == .wrapUp)
        #expect(GameStage.fromLaunchArguments(["app"]) == nil)
    }
}
