//
//  TeachingTests.swift
//  AI RPGTests
//
//  Spec 003 · Teach scene. Acceptance criteria 1–11 (and the core part of 19).
//  Written blind from docs/specs/003-teach-scene.md.
//

import Testing
@testable import AI_RPG

private func defaultBatch() -> [Tomato] {
    TomatoField.teachingBatch(seed: TomatoField.defaultTeachingSeed)
}

// MARK: - Tomato

@MainActor
@Suite("Spec 003 · Tomato")
struct TomatoTests {

    @Test("AC1: truth rule is redness + size > 1.0")
    func ripeRule() {
        #expect(Tomato(id: 0, redness: 0.8, size: 0.3).isRipe == true)
        #expect(Tomato(id: 0, redness: 0.5, size: 0.5).isRipe == false)
        #expect(Tomato(id: 1, redness: 1.0, size: 1.0).isRipe == true)
        #expect(Tomato(id: 2, redness: 0.0, size: 0.0).isRipe == false)
        #expect(Tomato(id: 3, redness: 0.2, size: 0.9).isRipe == true)
        #expect(Tomato(id: 4, redness: 0.9, size: 0.05).isRipe == false)
    }

    @Test("AC1: features is [redness, size]; init keeps values")
    func features() {
        let tomato = Tomato(id: 7, redness: 0.25, size: 0.75)
        #expect(tomato.id == 7)
        #expect(tomato.redness == 0.25)
        #expect(tomato.size == 0.75)
        #expect(tomato.features == [0.25, 0.75])
    }

    @Test("AC2: spoken description examples from the spec")
    func spokenExamples() {
        #expect(Tomato(id: 0, redness: 0.9, size: 0.2).spokenDescription == "Tomato: red, small")
        #expect(Tomato(id: 0, redness: 0.1, size: 0.9).spokenDescription == "Tomato: green, big")
        #expect(Tomato(id: 0, redness: 0.5, size: 0.5).spokenDescription == "Tomato: orange, medium")
    }

    @Test("AC2: description thresholds at 1/3 and 2/3",
          arguments: [
            (0.0, "green"), (0.33, "green"), (1.0 / 3.0, "orange"), (0.6, "orange"),
            (2.0 / 3.0, "red"), (1.0, "red"),
          ])
    func colourWords(redness: Double, word: String) {
        #expect(Tomato(id: 0, redness: redness, size: 0.0).spokenDescription == "Tomato: \(word), small")
    }

    @Test("AC2: size word thresholds at 1/3 and 2/3",
          arguments: [
            (0.0, "small"), (0.33, "small"), (1.0 / 3.0, "medium"), (0.6, "medium"),
            (2.0 / 3.0, "big"), (1.0, "big"),
          ])
    func sizeWords(size: Double, word: String) {
        #expect(Tomato(id: 0, redness: 1.0, size: size).spokenDescription == "Tomato: red, \(word)")
    }
}

// MARK: - TomatoField

@MainActor
@Suite("Spec 003 · TomatoField teaching batch")
struct TomatoFieldTests {

    @Test("AC3: 12 clear tomatoes, ids 0…11, exactly 6 ripe", arguments: [UInt64(1), 2, 2026, 0, 99])
    func batchShape(seed: UInt64) {
        let batch = TomatoField.teachingBatch(seed: seed)
        #expect(batch.count == 12)
        #expect(batch.map { $0.id } == Array(0..<12))
        #expect(batch.filter { $0.isRipe }.count == 6)
        for tomato in batch {
            #expect((0.0...1.0).contains(tomato.redness), "redness out of range: \(tomato)")
            #expect((0.0...1.0).contains(tomato.size), "size out of range: \(tomato)")
            #expect(abs(tomato.redness + tomato.size - 1.0) >= 0.15, "tomato too close to the line: \(tomato)")
        }
    }

    @Test("AC4: same seed gives equal batches; seeds 1 and 2 differ")
    func determinism() {
        #expect(TomatoField.teachingBatch(seed: 1) == TomatoField.teachingBatch(seed: 1))
        #expect(TomatoField.teachingBatch(seed: 2026) == TomatoField.teachingBatch(seed: 2026))
        #expect(TomatoField.teachingBatch(seed: 1) != TomatoField.teachingBatch(seed: 2))
    }

    @Test("Default teaching seed is 2026")
    func defaultSeed() {
        #expect(TomatoField.defaultTeachingSeed == 2026)
    }

    @Test("Product decision: the app's round mixes ripe and not-ripe tomatoes")
    func mixedOrder() {
        let ripeFlags = TomatoField.teachingBatch(seed: TomatoField.defaultTeachingSeed).map(\.isRipe)
        #expect(Set(ripeFlags.prefix(6)).count == 2, "the first six tomatoes are all the same kind")
    }
}

// MARK: - LabelledTomato and TeachingSession

@MainActor
@Suite("Spec 003 · TeachingSession")
struct TeachingSessionTests {

    @Test("LabelledTomato.isCorrect compares the answer with the truth")
    func labelledTomatoCorrectness() {
        let ripe = Tomato(id: 0, redness: 0.9, size: 0.8)
        let unripe = Tomato(id: 1, redness: 0.1, size: 0.2)
        #expect(LabelledTomato(tomato: ripe, saidRipe: true).isCorrect)
        #expect(!LabelledTomato(tomato: ripe, saidRipe: false).isCorrect)
        #expect(LabelledTomato(tomato: unripe, saidRipe: false).isCorrect)
        #expect(!LabelledTomato(tomato: unripe, saidRipe: true).isCorrect)
    }

    @Test("Minimum examples is 6")
    func minimum() {
        #expect(TeachingSession.minimumExamples == 6)
    }

    @Test("AC5: a new session starts at the first tomato with nothing labelled")
    func newSession() {
        let batch = defaultBatch()
        let session = TeachingSession(tomatoes: batch)
        #expect(session.tomatoes == batch)
        #expect(session.currentTomato == batch[0])
        #expect(session.labelled.isEmpty)
        #expect(session.canTrain == false)
        #expect(session.isFinished == false)
        #expect(session.examples.isEmpty)
        #expect(session.mistakeCount == 0)
    }

    @Test("AC6: labelling records the answer and moves to the next tomato")
    func labelOne() {
        let batch = defaultBatch()
        var session = TeachingSession(tomatoes: batch)
        session.label(ripe: true)
        #expect(session.labelled == [LabelledTomato(tomato: batch[0], saidRipe: true)])
        #expect(session.currentTomato == batch[1])
        session.label(ripe: false)
        #expect(session.labelled == [LabelledTomato(tomato: batch[0], saidRipe: true),
                                     LabelledTomato(tomato: batch[1], saidRipe: false)])
        #expect(session.currentTomato == batch[2])
        #expect(session.tomatoes == batch)
    }

    @Test("AC7: Train unlocks at 6 labels; session finishes at 12 and ignores more labels")
    func progressToFinish() {
        let batch = defaultBatch()
        var session = TeachingSession(tomatoes: batch)
        for n in 1...12 {
            session.label(ripe: n.isMultiple(of: 2))
            #expect(session.labelled.count == n)
            #expect(session.canTrain == (n >= 6), "canTrain wrong after \(n) labels")
            #expect(session.isFinished == (n == 12), "isFinished wrong after \(n) labels")
        }
        #expect(session.currentTomato == nil)
        let finished = session
        session.label(ripe: true)
        session.label(ripe: false)
        #expect(session == finished)
        #expect(session.labelled.count == 12)
    }

    @Test("AC7: canTrain is false at 5 labels")
    func fiveIsNotEnough() {
        var session = TeachingSession(tomatoes: defaultBatch())
        for _ in 0..<5 { session.label(ripe: true) }
        #expect(!session.canTrain)
        session.label(ripe: true)
        #expect(session.canTrain)
    }

    @Test("AC8: undo removes the last label and makes that tomato current")
    func undoLast() {
        let batch = defaultBatch()
        var session = TeachingSession(tomatoes: batch)
        session.label(ripe: true)
        session.label(ripe: false)
        session.label(ripe: true)
        session.undo()
        #expect(session.labelled == [LabelledTomato(tomato: batch[0], saidRipe: true),
                                     LabelledTomato(tomato: batch[1], saidRipe: false)])
        #expect(session.currentTomato == batch[2])
        // Relabel differently after undo.
        session.label(ripe: false)
        #expect(session.labelled.last == LabelledTomato(tomato: batch[2], saidRipe: false))
    }

    @Test("AC8: undo on an empty session changes nothing")
    func undoEmpty() {
        var session = TeachingSession(tomatoes: defaultBatch())
        let before = session
        session.undo()
        #expect(session == before)
    }

    @Test("AC8: undo after finishing reopens the last tomato and canTrain follows the count")
    func undoAfterFinish() {
        let batch = defaultBatch()
        var session = TeachingSession(tomatoes: batch)
        for _ in 0..<12 { session.label(ripe: true) }
        session.undo()
        #expect(!session.isFinished)
        #expect(session.currentTomato == batch[11])
        for _ in 0..<6 { session.undo() }
        #expect(session.labelled.count == 5)
        #expect(!session.canTrain)
        #expect(session.currentTomato == batch[5])
    }

    @Test("AC9: mistakeCount counts wrong labels")
    func mistakes() {
        let batch = defaultBatch()
        var session = TeachingSession(tomatoes: batch)
        // Answer tomatoes 0…3 correctly, 4…7 wrongly.
        for i in 0..<8 {
            let truth = batch[i].isRipe
            session.label(ripe: i < 4 ? truth : !truth)
        }
        #expect(session.mistakeCount == 4)
        session.undo()
        #expect(session.mistakeCount == 3)
    }

    @Test("AC9: all-correct and all-wrong rounds")
    func mistakesExtremes() {
        let batch = defaultBatch()
        var good = TeachingSession(tomatoes: batch)
        var bad = TeachingSession(tomatoes: batch)
        for tomato in batch {
            good.label(ripe: tomato.isRipe)
            bad.label(ripe: !tomato.isRipe)
        }
        #expect(good.mistakeCount == 0)
        #expect(bad.mistakeCount == 12)
        #expect(good.labelled.allSatisfy { $0.isCorrect })
    }

    @Test("AC10: examples follow the labels in order")
    func examples() {
        let batch = defaultBatch()
        var session = TeachingSession(tomatoes: batch)
        let answers = [true, false, false, true, true, false, true]
        for answer in answers { session.label(ripe: answer) }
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

    @Test("Wrong labels become bad data in examples (Wally believes the teacher)")
    func wrongLabelsKept() {
        let tomato = Tomato(id: 0, redness: 0.95, size: 0.9) // clearly ripe
        var session = TeachingSession(tomatoes: [tomato])
        session.label(ripe: false)
        #expect(session.examples == [TrainingExample(input: [0.95, 0.9], target: [0])])
    }
}

// MARK: - GameFlow additions

@MainActor
@Suite("Spec 003 · GameFlow teaching and brain")
struct GameFlowTeachingTests {

    @Test("AC11: initial teaching session and brain")
    func initialState() {
        let flow = GameFlow()
        #expect(flow.teaching == TeachingSession(tomatoes: TomatoField.teachingBatch(seed: 2026)))
        #expect(flow.brain == NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 2026))
    }

    @Test("AC11: restart() resets teaching and brain")
    func restartResets() {
        let flow = GameFlow()
        flow.advance()
        flow.teaching.label(ripe: true)
        flow.teaching.label(ripe: false)
        flow.brain.train(on: flow.teaching.examples, learningRate: 2.0, epochs: 5)
        #expect(flow.teaching.labelled.count == 2)
        #expect(flow.brain != NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 2026))

        flow.restart()
        #expect(flow.stage == .title)
        #expect(flow.teaching == TeachingSession(tomatoes: TomatoField.teachingBatch(seed: 2026)))
        #expect(flow.brain == NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 2026))
    }

    @Test("AC19: labelled examples stay in GameFlow when moving to the train stage")
    func examplesSurviveAdvance() {
        let flow = GameFlow(stage: .teach)
        for _ in 0..<6 { flow.teaching.label(ripe: true) }
        let taught = flow.teaching
        flow.advance()
        #expect(flow.stage == .train)
        #expect(flow.teaching == taught)
        #expect(flow.teaching.examples.count == 6)
    }
}
