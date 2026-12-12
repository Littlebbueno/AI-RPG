//
//  ExamTests.swift
//  AI RPGTests
//
//  Spec 005 · Test scene + wrap-up. Acceptance criteria 1–9.
//  Written blind from docs/specs/005-test-and-wrap-up.md.
//

import Testing
@testable import AI_RPG

private func wallyBrain() -> NeuralNetwork {
    NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 2026)
}

// MARK: - WallyGuess

@MainActor
@Suite("Spec 005 · WallyGuess")
struct WallyGuessTests {

    private let ripeTomato = Tomato(id: 0, redness: 0.9, size: 0.8)
    private let unripeTomato = Tomato(id: 1, redness: 0.1, size: 0.2)

    @Test("AC2: 0.92 on a ripe tomato is a correct, 92% sure 'ripe'")
    func confidentRight() {
        let g = WallyGuess(tomato: ripeTomato, ripeProbability: 0.92)
        #expect(g.tomato == ripeTomato)
        #expect(g.ripeProbability == 0.92)
        #expect(g.saysRipe)
        #expect(g.isCorrect)
        #expect(g.confidencePercent == 92)
    }

    @Test("AC2: 0.3 on a ripe tomato is a wrong, 70% sure 'not yet'")
    func confidentWrong() {
        let g = WallyGuess(tomato: ripeTomato, ripeProbability: 0.3)
        #expect(!g.saysRipe)
        #expect(!g.isCorrect)
        #expect(g.confidencePercent == 70)
    }

    @Test("AC2: exactly 0.5 counts as ripe")
    func halfIsRipe() {
        let g = WallyGuess(tomato: unripeTomato, ripeProbability: 0.5)
        #expect(g.saysRipe)
        #expect(!g.isCorrect)
        #expect(g.confidencePercent == 50)
        #expect(WallyGuess(tomato: unripeTomato, ripeProbability: 0.4999).saysRipe == false)
    }

    @Test("Confidence on unripe tomatoes and rounding")
    func unripeAndRounding() {
        let g = WallyGuess(tomato: unripeTomato, ripeProbability: 0.1)
        #expect(!g.saysRipe)
        #expect(g.isCorrect)
        #expect(g.confidencePercent == 90)
        #expect(WallyGuess(tomato: ripeTomato, ripeProbability: 0.876).confidencePercent == 88)
        #expect(WallyGuess(tomato: ripeTomato, ripeProbability: 0.999).confidencePercent == 100)
        #expect(WallyGuess(tomato: unripeTomato, ripeProbability: 0.0004).confidencePercent == 100)
    }
}

// MARK: - Exam

@MainActor
@Suite("Spec 005 · Exam")
struct ExamTests {

    @Test("AC1: the six new tomatoes, exactly and in order")
    func newTomatoes() {
        let expected = [
            Tomato(id: 100, redness: 0.90, size: 0.85),
            Tomato(id: 101, redness: 0.10, size: 0.75),
            Tomato(id: 102, redness: 0.90, size: 0.25),
            Tomato(id: 103, redness: 0.20, size: 0.20),
            Tomato(id: 104, redness: 0.75, size: 0.60),
            Tomato(id: 105, redness: 0.40, size: 0.30),
        ]
        #expect(Exam.newTomatoes == expected)
        #expect(Exam.newTomatoes.map { $0.isRipe } == [true, false, true, false, true, false])
    }

    @Test("AC3: guesses are the network's predictions, in order", arguments: [UInt64(1), 2026])
    func guesses(seed: UInt64) {
        let net = NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: seed)
        let guesses = Exam.guesses(of: net)
        #expect(guesses.count == 6)
        for (guess, tomato) in zip(guesses, Exam.newTomatoes) {
            #expect(guess.tomato == tomato)
            #expect(guess.ripeProbability == net.predict(tomato.features)[0])
        }
        #expect(Exam.score(guesses) == guesses.filter { $0.isCorrect }.count)
    }

    @Test("AC3: guesses on a custom list and score counting")
    func customTomatoesAndScore() {
        let tomatoes = [Tomato(id: 1, redness: 0.9, size: 0.9), Tomato(id: 2, redness: 0.1, size: 0.1)]
        let net = wallyBrain()
        let guesses = Exam.guesses(of: net, on: tomatoes)
        #expect(guesses.map { $0.tomato } == tomatoes)

        let ripe = Tomato(id: 3, redness: 0.9, size: 0.9)
        let unripe = Tomato(id: 4, redness: 0.1, size: 0.1)
        let mixed = [
            WallyGuess(tomato: ripe, ripeProbability: 0.9),   // correct
            WallyGuess(tomato: ripe, ripeProbability: 0.2),   // wrong
            WallyGuess(tomato: unripe, ripeProbability: 0.1), // correct
            WallyGuess(tomato: unripe, ripeProbability: 0.7), // wrong
            WallyGuess(tomato: unripe, ripeProbability: 0.3), // correct
        ]
        #expect(Exam.score(mixed) == 3)
        #expect(Exam.score([]) == 0)
    }

    @Test("AC4: the unvaried (all-red) examples")
    func unvariedExamples() {
        let expected = [
            TrainingExample(input: [0.85, 0.90], target: [1]),
            TrainingExample(input: [0.80, 0.65], target: [1]),
            TrainingExample(input: [0.90, 0.45], target: [1]),
            TrainingExample(input: [0.85, 0.05], target: [0]),
            TrainingExample(input: [0.80, 0.10], target: [0]),
            TrainingExample(input: [0.90, 0.00], target: [0]),
        ]
        #expect(Exam.unvariedExamples == expected)
    }

    @Test("AC5: unvariedWally is seed 2026 trained 300 epochs at lr 2.0, deterministically")
    func unvariedWally() {
        var expected = wallyBrain()
        _ = expected.train(on: Exam.unvariedExamples, learningRate: 2.0, epochs: 300)
        #expect(Exam.unvariedWally() == expected)
        #expect(Exam.unvariedWally() == Exam.unvariedWally())
        #expect(Exam.unvariedWally() != wallyBrain())
    }

    @Test("AC6: Unvaried Wally thinks big means ripe and scores 3 of 6")
    func unvariedWallyIsFooled() {
        let guesses = Exam.guesses(of: Exam.unvariedWally())
        let byId = Dictionary(uniqueKeysWithValues: guesses.map { ($0.tomato.id, $0) })
        #expect(byId[101]?.saysRipe == true)   // big green → wrong
        #expect(byId[102]?.saysRipe == false)  // small red → wrong
        #expect(byId[105]?.saysRipe == true)   // small orange → wrong
        for id in [101, 102, 105] { #expect(byId[id]?.isCorrect == false, "tomato \(id)") }
        for id in [100, 103, 104] { #expect(byId[id]?.isCorrect == true, "tomato \(id)") }
        #expect(Exam.score(guesses) == 3)
    }

    @Test("AC7: Wally taught all 12 tomatoes truthfully generalises better than Unvaried Wally")
    func goodDataGeneralises() {
        var teaching = TeachingSession(tomatoes: TomatoField.teachingBatch(seed: 2026))
        while let tomato = teaching.currentTomato { teaching.label(ripe: tomato.isRipe) }
        var session = TrainingSession(network: wallyBrain(), examples: teaching.examples)
        session.trainRound()
        let good = Exam.score(Exam.guesses(of: session.network))
        let bad = Exam.score(Exam.guesses(of: Exam.unvariedWally()))
        #expect(good >= 4)
        #expect(good > bad)
    }

    @Test("Wally's brain has 17 numbers (as the wrap-up says)")
    func seventeenNumbers() {
        let net = wallyBrain()
        let count = net.hiddenWeights.flatMap { $0 }.count + net.hiddenBiases.count
            + net.outputWeights.flatMap { $0 }.count + net.outputBiases.count
        #expect(count == 17)
    }
}

// MARK: - NextWordModel

@MainActor
@Suite("Spec 005 · NextWordModel")
struct NextWordModelTests {

    private func close(_ a: [WordGuess], _ b: [(String, Double)]) -> Bool {
        a.count == b.count && zip(a, b).allSatisfy { $0.word == $1.0 && abs($0.probability - $1.1) <= 1e-9 }
    }

    @Test("Wally's sentences are exactly the documented six")
    func sentences() {
        #expect(NextWordModel.wallySentences == [
            "ripe tomatoes are red and big",
            "ripe tomatoes are sweet and big",
            "ripe tomatoes are red and shiny",
            "green tomatoes are small and sour",
            "wally likes red tomatoes",
            "wally sorts tomatoes into baskets",
        ])
    }

    @Test("AC8: after 'and' → big 50%, shiny 25%, sour 25%")
    func afterAnd() {
        let model = NextWordModel(sentences: NextWordModel.wallySentences)
        let guesses = model.guesses(after: "and")
        #expect(guesses == [
            WordGuess(word: "big", probability: 0.5),
            WordGuess(word: "shiny", probability: 0.25),
            WordGuess(word: "sour", probability: 0.25),
        ])
    }

    @Test("AC8: lookup is case-insensitive; end words and unknown words give nothing")
    func caseAndEmpty() {
        let model = NextWordModel(sentences: NextWordModel.wallySentences)
        #expect(model.guesses(after: "AND") == model.guesses(after: "and"))
        #expect(model.guesses(after: "And") == model.guesses(after: "and"))
        #expect(model.guesses(after: "baskets").isEmpty)
        #expect(model.guesses(after: "zebra").isEmpty)
    }

    @Test("AC9: after 'tomatoes' and 'red'")
    func tomatoesAndRed() {
        let model = NextWordModel(sentences: NextWordModel.wallySentences)
        #expect(close(model.guesses(after: "tomatoes"), [("are", 0.8), ("into", 0.2)]))
        #expect(close(model.guesses(after: "red"), [("and", 2.0 / 3.0), ("tomatoes", 1.0 / 3.0)]))
    }

    @Test("Sentences are lower-cased; pairs never cross sentence boundaries")
    func lowercasingAndBoundaries() {
        let model = NextWordModel(sentences: ["The Cat sat", "cat ran", "sat the"])
        #expect(close(model.guesses(after: "cat"), [("ran", 0.5), ("sat", 0.5)]))
        #expect(close(model.guesses(after: "the"), [("cat", 1.0)]))
        // "sat" ends sentence 1; in sentence 3 it is followed by "the".
        #expect(close(model.guesses(after: "sat"), [("the", 1.0)]))
        #expect(model.guesses(after: "ran").isEmpty)
    }

    @Test("Ties are alphabetical, higher probability first")
    func ordering() {
        let model = NextWordModel(sentences: ["a z", "a y", "a x", "a y"])
        #expect(model.guesses(after: "a").map { $0.word } == ["y", "x", "z"])
        #expect(close(model.guesses(after: "a"), [("y", 0.5), ("x", 0.25), ("z", 0.25)]))
    }

    @Test("Probabilities after a word add up to 1")
    func sumToOne() {
        let model = NextWordModel(sentences: NextWordModel.wallySentences)
        for word in ["ripe", "tomatoes", "are", "red", "and", "wally", "green"] {
            let total = model.guesses(after: word).reduce(0) { $0 + $1.probability }
            #expect(abs(total - 1) <= 1e-9, "after \(word)")
        }
        #expect(NextWordModel(sentences: []).guesses(after: "and").isEmpty)
        #expect(NextWordModel(sentences: NextWordModel.wallySentences) == NextWordModel(sentences: NextWordModel.wallySentences))
    }
}
