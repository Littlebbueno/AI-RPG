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

    @Test("AC1: with no holes the truth rule is redness + size > 1.0")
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
        #expect(tomato.features == [0.25, 0.75, 0])
    }

    @Test("AC2: spoken description examples from the spec")
    func spokenExamples() {
        #expect(Tomato(id: 0, redness: 0.9, size: 0.2).spokenDescription == "Tomato: red, small, no holes")
        #expect(Tomato(id: 0, redness: 0.1, size: 0.9).spokenDescription == "Tomato: green, big, no holes")
        #expect(Tomato(id: 0, redness: 0.5, size: 0.5).spokenDescription == "Tomato: orange, medium, no holes")
    }

    @Test("AC2: description thresholds at 1/3 and 2/3",
          arguments: [
            (0.0, "green"), (0.33, "green"), (1.0 / 3.0, "orange"), (0.6, "orange"),
            (2.0 / 3.0, "red"), (1.0, "red"),
          ])
    func colourWords(redness: Double, word: String) {
        #expect(Tomato(id: 0, redness: redness, size: 0.0).spokenDescription == "Tomato: \(word), small, no holes")
    }

    @Test("AC2: size word thresholds at 1/3 and 2/3",
          arguments: [
            (0.0, "small"), (0.33, "small"), (1.0 / 3.0, "medium"), (0.6, "medium"),
            (2.0 / 3.0, "big"), (1.0, "big"),
          ])
    func sizeWords(size: Double, word: String) {
        #expect(Tomato(id: 0, redness: 1.0, size: size).spokenDescription == "Tomato: red, \(word), no holes")
    }

    @Test("Spec 011 AC1: good needs redness + size > 1 and holes < 1/3")
    func holesRule() {
        #expect(Tomato(id: 0, redness: 0.9, size: 0.9, holes: 0.1).isRipe)
        #expect(Tomato(id: 0, redness: 0.9, size: 0.9, holes: 0.33).isRipe)
        #expect(!Tomato(id: 0, redness: 0.9, size: 0.9, holes: 0.34).isRipe)
        #expect(!Tomato(id: 0, redness: 0.9, size: 0.9, holes: 0.9).isRipe)
        #expect(!Tomato(id: 0, redness: 0.2, size: 0.2, holes: 0).isRipe)
        #expect(!Tomato(id: 0, redness: 0.2, size: 0.2, holes: 0.9).isRipe)
        #expect(Tomato.holesLimit == 1.0 / 3.0)
    }

    @Test("Spec 011 AC1: holes defaults to 0 and features is [redness, size, holes]")
    func holesDefaultAndFeatures() {
        #expect(Tomato(id: 0, redness: 0.9, size: 0.9).holes == 0)
        let tomato = Tomato(id: 3, redness: 0.25, size: 0.75, holes: 0.5)
        #expect(tomato.holes == 0.5)
        #expect(tomato.features == [0.25, 0.75, 0.5])
    }

    @Test("Spec 011 AC2: spoken description with holes")
    func spokenHoles() {
        #expect(Tomato(id: 0, redness: 0.9, size: 0.9, holes: 0.0).spokenDescription == "Tomato: red, big, no holes")
        #expect(Tomato(id: 0, redness: 0.5, size: 0.5, holes: 0.5).spokenDescription == "Tomato: orange, medium, some holes")
        #expect(Tomato(id: 0, redness: 0.1, size: 0.1, holes: 0.9).spokenDescription == "Tomato: green, small, many holes")
    }

    @Test("Spec 011 AC2: holes word thresholds at 1/3 and 2/3",
          arguments: [
            (0.0, "no holes"), (0.33, "no holes"), (1.0 / 3.0, "some holes"), (0.5, "some holes"),
            (0.66, "some holes"), (2.0 / 3.0, "many holes"), (1.0, "many holes"),
          ])
    func holesWords(holes: Double, words: String) {
        #expect(Tomato(id: 0, redness: 1.0, size: 1.0, holes: holes).spokenDescription == "Tomato: red, big, \(words)")
    }
}

// MARK: - TomatoField

@MainActor
@Suite("Spec 003 · TomatoField teaching batch")
struct TomatoFieldTests {

    /// Slot kinds of spec 011, in id order: G good, H beautiful but holey, C clean but wrong colour/size.
    private static let slots = Array("GHGCGHCGHGCG")

    @Test("Spec 011 AC3: 12 tomatoes, ids 0…11, 6 good, values in [0, 1], margins from the colour line and the holes limit",
          arguments: [UInt64(1), 2, 2026, 0, 99])
    func batchShape(seed: UInt64) {
        let batch = TomatoField.teachingBatch(seed: seed)
        #expect(batch.count == 12)
        #expect(batch.map { $0.id } == Array(0..<12))
        #expect(batch.filter { $0.isRipe }.count == 6)
        for tomato in batch {
            #expect((0.0...1.0).contains(tomato.redness), "redness out of range: \(tomato)")
            #expect((0.0...1.0).contains(tomato.size), "size out of range: \(tomato)")
            #expect((0.0...1.0).contains(tomato.holes), "holes out of range: \(tomato)")
            #expect(abs(tomato.redness + tomato.size - 1.0) >= 0.15, "tomato too close to the colour line: \(tomato)")
            #expect(abs(tomato.holes - Tomato.holesLimit) >= 0.15 - 1e-12, "tomato too close to the holes limit: \(tomato)")
        }
    }

    @Test("Spec 011 AC3: slot pattern G H G C G H C G H G C G", arguments: [UInt64(1), 2, 2026, 0, 99])
    func slotPattern(seed: UInt64) {
        let batch = TomatoField.teachingBatch(seed: seed)
        for (tomato, kind) in zip(batch, Self.slots) {
            let colour = tomato.redness + tomato.size
            switch kind {
            case "G":   // good: ripe colour, clean
                #expect(tomato.isRipe, "slot \(tomato.id) should be good: \(tomato)")
                #expect(colour > 1 && tomato.holes <= Tomato.holesLimit - 0.15 + 1e-12, "slot \(tomato.id) G: \(tomato)")
            case "H":   // beautiful but holey
                #expect(!tomato.isRipe, "slot \(tomato.id) should be bad: \(tomato)")
                #expect(colour > 1 && tomato.holes >= Tomato.holesLimit + 0.15 - 1e-12, "slot \(tomato.id) H: \(tomato)")
            default:    // clean but wrong colour or size
                #expect(!tomato.isRipe, "slot \(tomato.id) should be bad: \(tomato)")
                #expect(colour < 1 && tomato.holes <= Tomato.holesLimit - 0.15 + 1e-12, "slot \(tomato.id) C: \(tomato)")
            }
        }
    }

    @Test("Spec 011 AC3: seed 2026 starts with the three values from the spec")
    func seed2026Prefix() {
        let batch = TomatoField.teachingBatch(seed: 2026)
        let expected: [(Double, Double, Double)] = [
            (0.6518054188393808, 0.6866205714479614, 0.15203683835908122),
            (0.9695485406982934, 0.9023637553636121, 0.7523510408079669),
            (0.5079353096308274, 0.6893317793052701, 0.12544363733442376),
        ]
        for (i, values) in expected.enumerated() {
            #expect(abs(batch[i].redness - values.0) < 1e-12, "id \(i) redness \(batch[i].redness)")
            #expect(abs(batch[i].size - values.1) < 1e-12, "id \(i) size \(batch[i].size)")
            #expect(abs(batch[i].holes - values.2) < 1e-12, "id \(i) holes \(batch[i].holes)")
        }
        #expect(batch[0].isRipe && !batch[1].isRipe && batch[2].isRipe)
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
        #expect(session.examples == [TrainingExample(input: [0.95, 0.9, 0], target: [0])])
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
        #expect(flow.brain == NeuralNetwork(inputCount: 3, hiddenCount: 4, outputCount: 1, seed: 2026))
    }

    @Test("Spec 011 AC4: the fresh brain has 3 inputs, 4 hidden neurons and 21 numbers")
    func freshBrainHasThreeInputs() {
        let brain = GameFlow().brain
        #expect(brain.inputCount == 3)
        #expect(brain.hiddenWeights.count == 4)
        #expect(brain.hiddenWeights.allSatisfy { $0.count == 3 })
        #expect(brain.hiddenBiases.count == 4)
        #expect(brain.outputWeights.count == 1)
        #expect(brain.outputWeights.allSatisfy { $0.count == 4 })
        #expect(brain.outputBiases.count == 1)
        let total = brain.hiddenWeights.reduce(0) { $0 + $1.count } + brain.hiddenBiases.count
            + brain.outputWeights.reduce(0) { $0 + $1.count } + brain.outputBiases.count
        #expect(total == 21)
    }

    @Test("AC11: restart() resets teaching and brain")
    func restartResets() {
        let flow = GameFlow()
        flow.advance()
        flow.teaching.label(ripe: true)
        flow.teaching.label(ripe: false)
        flow.brain.train(on: flow.teaching.examples, learningRate: 2.0, epochs: 5)
        #expect(flow.teaching.labelled.count == 2)
        #expect(flow.brain != NeuralNetwork(inputCount: 3, hiddenCount: 4, outputCount: 1, seed: 2026))

        flow.restart()
        #expect(flow.stage == .title)
        #expect(flow.teaching == TeachingSession(tomatoes: TomatoField.teachingBatch(seed: 2026)))
        #expect(flow.brain == NeuralNetwork(inputCount: 3, hiddenCount: 4, outputCount: 1, seed: 2026))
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
