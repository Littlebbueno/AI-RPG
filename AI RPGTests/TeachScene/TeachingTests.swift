//
//  TeachingTests.swift
//  AI RPGTests
//
//  Spec 003 · Teach scene. Acceptance criteria 1–11 (and the core part of 19).
//  Written blind from docs/specs/003-teach-scene.md.
//

import Testing
@testable import AI_RPG

private func defaultBatch() -> [Apple] {
    Orchard.teachingBatch(seed: Orchard.defaultTeachingSeed)
}

// MARK: - Apple

@MainActor
@Suite("Spec 003 · Apple")
struct AppleTests {

    @Test("Spec 013 AC1: truth rule is redness - damage > 0.4")
    func bestRule() {
        #expect(Apple(id: 0, redness: 0.9, damage: 0.1).isBest == true)
        #expect(Apple(id: 0, redness: 0.8, damage: 0.39).isBest == true)
        #expect(Apple(id: 0, redness: 0.9, damage: 0.5).isBest == false)
        #expect(Apple(id: 0, redness: 0.5, damage: 0.0).isBest == true)
        #expect(Apple(id: 0, redness: 0.3, damage: 0.0).isBest == false)
        #expect(Apple(id: 0, redness: 0.4, damage: 0.0).isBest == false, "at the line is not best")
        #expect(Apple(id: 0, redness: 0.9, damage: 0.5).isBest == false, "red but damaged")
    }

    @Test("Spec 013 AC2: features is [redness, damage]; init keeps values")
    func features() {
        let apple = Apple(id: 7, redness: 0.25, damage: 0.75)
        #expect(apple.id == 7)
        #expect(apple.redness == 0.25)
        #expect(apple.damage == 0.75)
        #expect(apple.features == [0.25, 0.75])
    }

    @Test("Spec 013 AC2: spoken description examples from the spec")
    func spokenExamples() {
        #expect(Apple(id: 0, redness: 0.9, damage: 0.1).spokenDescription == "Apple: red, undamaged")
        #expect(Apple(id: 0, redness: 0.5, damage: 0.5).spokenDescription == "Apple: orange, a few holes")
        #expect(Apple(id: 0, redness: 0.1, damage: 0.9).spokenDescription == "Apple: green, many holes")
    }

    @Test("AC2: colour word thresholds at 1/3 and 2/3",
          arguments: [
            (0.0, "green"), (0.33, "green"), (1.0 / 3.0, "orange"), (0.6, "orange"),
            (2.0 / 3.0, "red"), (1.0, "red"),
          ])
    func colourWords(redness: Double, word: String) {
        #expect(Apple(id: 0, redness: redness, damage: 0.0).spokenDescription == "Apple: \(word), undamaged")
    }

    @Test("Spec 013 AC2: damage word cut points",
          arguments: [
            (0.0, "undamaged"), (0.333, "undamaged"), (0.334, "a few holes"), (0.5, "a few holes"),
            (0.666, "a few holes"), (0.667, "many holes"), (1.0, "many holes"),
          ])
    func damageWords(damage: Double, word: String) {
        #expect(Apple(id: 0, redness: 1.0, damage: damage).spokenDescription == "Apple: red, \(word)")
    }
}

// MARK: - Orchard

@MainActor
@Suite("Spec 003 · Orchard teaching batch")
struct OrchardTests {

    @Test("AC3: 12 clear apples, ids 0…11, exactly 6 best", arguments: [UInt64(1), 2, 2026, 0, 99])
    func batchShape(seed: UInt64) {
        let batch = Orchard.teachingBatch(seed: seed)
        #expect(batch.count == 12)
        #expect(batch.map { $0.id } == Array(0..<12))
        #expect(batch.filter { $0.isBest }.count == 6)
        for apple in batch {
            #expect((0.0...1.0).contains(apple.redness), "redness out of range: \(apple)")
            #expect((0.0...1.0).contains(apple.damage), "damage out of range: \(apple)")
            #expect(abs(apple.redness - apple.damage - 0.4) >= 0.15, "apple too close to the line: \(apple)")
        }
    }

    @Test("AC4: same seed gives equal batches; seeds 1 and 2 differ")
    func determinism() {
        #expect(Orchard.teachingBatch(seed: 1) == Orchard.teachingBatch(seed: 1))
        #expect(Orchard.teachingBatch(seed: 2026) == Orchard.teachingBatch(seed: 2026))
        #expect(Orchard.teachingBatch(seed: 1) != Orchard.teachingBatch(seed: 2))
    }

    @Test("Spec 013 AC4 / spec 017 AC2: golden apples for the default seed (set, not index)")
    func goldenApples() {
        let b = defaultBatch()
        func has(_ r: Double, _ d: Double, best: Bool) {
            let found = b.contains { abs($0.redness - r) <= 0.01 && abs($0.damage - d) <= 0.01 && $0.isBest == best }
            #expect(found, "no apple (\(r), \(d)) best=\(best) in the batch")
        }
        has(0.79, 0.73, best: false)
        has(0.95, 0.80, best: false)
        has(0.33, 0.23, best: false)
        has(0.69, 0.13, best: true)
    }

    @Test("Spec 017 AC1: best and not best alternate starting with best; first six hold 3 + 3",
          arguments: [UInt64(2026), 1, 7, 42])
    func alternatingOrder(seed: UInt64) {
        let batch = Orchard.teachingBatch(seed: seed)
        #expect(batch.map { $0.id } == Array(0..<12))
        #expect(batch.filter { $0.isBest }.count == 6)
        for (i, apple) in batch.enumerated() {
            #expect(apple.isBest == i.isMultiple(of: 2), "seed \(seed): apple \(i) isBest = \(apple.isBest)")
        }
        let firstSix = batch.prefix(6)
        #expect(firstSix.filter { $0.isBest }.count == 3)
        #expect(firstSix.filter { !$0.isBest }.count == 3)
    }

    @Test("Spec 017 AC2: seed 2026 keeps every apple at least the margin from the line")
    func marginKept() {
        for apple in Orchard.teachingBatch(seed: 2026) {
            #expect(abs(apple.redness - apple.damage - 0.4) >= 0.15, "apple too close to the line: \(apple)")
        }
    }

    @Test("Default teaching seed is 2026")
    func defaultSeed() {
        #expect(Orchard.defaultTeachingSeed == 2026)
    }

    @Test("Product decision: the app's round mixes ripe and not-ripe apples")
    func mixedOrder() {
        let ripeFlags = Orchard.teachingBatch(seed: Orchard.defaultTeachingSeed).map(\.isBest)
        #expect(Set(ripeFlags.prefix(6)).count == 2, "the first six apples are all the same kind")
    }
}

// MARK: - LabelledApple and TeachingSession

@MainActor
@Suite("Spec 003 · TeachingSession")
struct TeachingSessionTests {

    @Test("LabelledApple.isCorrect compares the answer with the truth")
    func labelledAppleCorrectness() {
        let ripe = Apple(id: 0, redness: 0.9, damage: 0.1)
        let unripe = Apple(id: 1, redness: 0.1, damage: 0.8)
        #expect(LabelledApple(apple: ripe, saidBest: true).isCorrect)
        #expect(!LabelledApple(apple: ripe, saidBest: false).isCorrect)
        #expect(LabelledApple(apple: unripe, saidBest: false).isCorrect)
        #expect(!LabelledApple(apple: unripe, saidBest: true).isCorrect)
    }

    @Test("Minimum examples is 6")
    func minimum() {
        #expect(TeachingSession.minimumExamples == 6)
    }

    @Test("AC5: a new session starts at the first apple with nothing labelled")
    func newSession() {
        let batch = defaultBatch()
        let session = TeachingSession(apples: batch)
        #expect(session.apples == batch)
        #expect(session.currentApple == batch[0])
        #expect(session.labelled.isEmpty)
        #expect(session.canTrain == false)
        #expect(session.isFinished == false)
        #expect(session.examples.isEmpty)
        #expect(session.mistakeCount == 0)
    }

    @Test("AC6: labelling records the answer and moves to the next apple")
    func labelOne() {
        let batch = defaultBatch()
        var session = TeachingSession(apples: batch)
        session.label(best: true)
        #expect(session.labelled == [LabelledApple(apple: batch[0], saidBest: true)])
        #expect(session.currentApple == batch[1])
        session.label(best: false)
        #expect(session.labelled == [LabelledApple(apple: batch[0], saidBest: true),
                                     LabelledApple(apple: batch[1], saidBest: false)])
        #expect(session.currentApple == batch[2])
        #expect(session.apples == batch)
    }

    @Test("AC7: Train unlocks at 6 labels; session finishes at 12 and ignores more labels")
    func progressToFinish() {
        let batch = defaultBatch()
        var session = TeachingSession(apples: batch)
        for n in 1...12 {
            session.label(best: n.isMultiple(of: 2))
            #expect(session.labelled.count == n)
            #expect(session.canTrain == (n >= 6), "canTrain wrong after \(n) labels")
            #expect(session.isFinished == (n == 12), "isFinished wrong after \(n) labels")
        }
        #expect(session.currentApple == nil)
        let finished = session
        session.label(best: true)
        session.label(best: false)
        #expect(session == finished)
        #expect(session.labelled.count == 12)
    }

    @Test("AC7: canTrain is false at 5 labels")
    func fiveIsNotEnough() {
        var session = TeachingSession(apples: defaultBatch())
        for _ in 0..<5 { session.label(best: true) }
        #expect(!session.canTrain)
        session.label(best: true)
        #expect(session.canTrain)
    }

    @Test("AC8: undo removes the last label and makes that apple current")
    func undoLast() {
        let batch = defaultBatch()
        var session = TeachingSession(apples: batch)
        session.label(best: true)
        session.label(best: false)
        session.label(best: true)
        session.undo()
        #expect(session.labelled == [LabelledApple(apple: batch[0], saidBest: true),
                                     LabelledApple(apple: batch[1], saidBest: false)])
        #expect(session.currentApple == batch[2])
        // Relabel differently after undo.
        session.label(best: false)
        #expect(session.labelled.last == LabelledApple(apple: batch[2], saidBest: false))
    }

    @Test("AC8: undo on an empty session changes nothing")
    func undoEmpty() {
        var session = TeachingSession(apples: defaultBatch())
        let before = session
        session.undo()
        #expect(session == before)
    }

    @Test("AC8: undo after finishing reopens the last apple and canTrain follows the count")
    func undoAfterFinish() {
        let batch = defaultBatch()
        var session = TeachingSession(apples: batch)
        for _ in 0..<12 { session.label(best: true) }
        session.undo()
        #expect(!session.isFinished)
        #expect(session.currentApple == batch[11])
        for _ in 0..<6 { session.undo() }
        #expect(session.labelled.count == 5)
        #expect(!session.canTrain)
        #expect(session.currentApple == batch[5])
    }

    @Test("AC9: mistakeCount counts wrong labels")
    func mistakes() {
        let batch = defaultBatch()
        var session = TeachingSession(apples: batch)
        // Answer apples 0…3 correctly, 4…7 wrongly.
        for i in 0..<8 {
            let truth = batch[i].isBest
            session.label(best: i < 4 ? truth : !truth)
        }
        #expect(session.mistakeCount == 4)
        session.undo()
        #expect(session.mistakeCount == 3)
    }

    @Test("AC9: all-correct and all-wrong rounds")
    func mistakesExtremes() {
        let batch = defaultBatch()
        var good = TeachingSession(apples: batch)
        var bad = TeachingSession(apples: batch)
        for apple in batch {
            good.label(best: apple.isBest)
            bad.label(best: !apple.isBest)
        }
        #expect(good.mistakeCount == 0)
        #expect(bad.mistakeCount == 12)
        #expect(good.labelled.allSatisfy { $0.isCorrect })
    }

    @Test("AC10: examples follow the labels in order")
    func examples() {
        let batch = defaultBatch()
        var session = TeachingSession(apples: batch)
        let answers = [true, false, false, true, true, false, true]
        for answer in answers { session.label(best: answer) }
        let examples = session.examples
        #expect(examples.count == answers.count)
        for (i, example) in examples.enumerated() {
            #expect(example.input == batch[i].features)
            #expect(example.target == (answers[i] ? [1] : [0]))
        }
        #expect(examples == zip(batch, answers).map {
            TrainingExample(input: $0.features, target: $1 ? [1] : [0])
        })
    }

    @Test("Wrong labels become bad data in examples (Pip believes the teacher)")
    func wrongLabelsKept() {
        let apple = Apple(id: 0, redness: 0.95, damage: 0.05) // clearly best
        var session = TeachingSession(apples: [apple])
        session.label(best: false)
        #expect(session.examples == [TrainingExample(input: [0.95, 0.05], target: [0])])
    }
}

// MARK: - GameFlow additions

@MainActor
@Suite("Spec 003 · GameFlow teaching and brain")
struct GameFlowTeachingTests {

    @Test("AC11: initial teaching session and brain")
    func initialState() {
        let flow = GameFlow()
        #expect(flow.teaching == TeachingSession(apples: Orchard.teachingBatch(seed: 2026)))
        #expect(flow.brain == NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 2026))
    }

    @Test("AC11: restart() resets teaching and brain")
    func restartResets() {
        let flow = GameFlow()
        flow.advance()
        flow.teaching.label(best: true)
        flow.teaching.label(best: false)
        flow.brain.train(on: flow.teaching.examples, learningRate: 2.0, epochs: 5)
        #expect(flow.teaching.labelled.count == 2)
        #expect(flow.brain != NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 2026))

        flow.restart()
        #expect(flow.stage == .title)
        #expect(flow.teaching == TeachingSession(apples: Orchard.teachingBatch(seed: 2026)))
        #expect(flow.brain == NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 2026))
    }

    @Test("AC19: labelled examples stay in GameFlow when moving to the train stage")
    func examplesSurviveAdvance() {
        let flow = GameFlow(stage: .teach)
        for _ in 0..<6 { flow.teaching.label(best: true) }
        let taught = flow.teaching
        flow.advance()
        #expect(flow.stage == .train)
        #expect(flow.teaching == taught)
        #expect(flow.teaching.examples.count == 6)
    }
}
