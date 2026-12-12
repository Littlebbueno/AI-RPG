//
//  ExamTests.swift
//  AI RPGTests
//
//  Spec 005 · Test scene + wrap-up. Acceptance criteria 1–9.
//  Written blind from docs/specs/005-test-and-wrap-up.md.
//

import Testing
@testable import AI_RPG

private func pipBrain() -> NeuralNetwork {
    NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 2026)
}

// MARK: - PipGuess

@MainActor
@Suite("Spec 005 · PipGuess")
struct PipGuessTests {

    private let ripeApple = Apple(id: 0, redness: 0.9, size: 0.8)
    private let unripeApple = Apple(id: 1, redness: 0.1, size: 0.2)

    @Test("AC2: 0.92 on a ripe apple is a correct, 92% sure 'ripe'")
    func confidentRight() {
        let g = PipGuess(apple: ripeApple, ripeProbability: 0.92)
        #expect(g.apple == ripeApple)
        #expect(g.ripeProbability == 0.92)
        #expect(g.saysRipe)
        #expect(g.isCorrect)
        #expect(g.confidencePercent == 92)
    }

    @Test("AC2: 0.3 on a ripe apple is a wrong, 70% sure 'not yet'")
    func confidentWrong() {
        let g = PipGuess(apple: ripeApple, ripeProbability: 0.3)
        #expect(!g.saysRipe)
        #expect(!g.isCorrect)
        #expect(g.confidencePercent == 70)
    }

    @Test("AC2: exactly 0.5 counts as ripe")
    func halfIsRipe() {
        let g = PipGuess(apple: unripeApple, ripeProbability: 0.5)
        #expect(g.saysRipe)
        #expect(!g.isCorrect)
        #expect(g.confidencePercent == 50)
        #expect(PipGuess(apple: unripeApple, ripeProbability: 0.4999).saysRipe == false)
    }

    @Test("Confidence on unripe apples and rounding")
    func unripeAndRounding() {
        let g = PipGuess(apple: unripeApple, ripeProbability: 0.1)
        #expect(!g.saysRipe)
        #expect(g.isCorrect)
        #expect(g.confidencePercent == 90)
        #expect(PipGuess(apple: ripeApple, ripeProbability: 0.876).confidencePercent == 88)
        #expect(PipGuess(apple: ripeApple, ripeProbability: 0.999).confidencePercent == 100)
        #expect(PipGuess(apple: unripeApple, ripeProbability: 0.0004).confidencePercent == 100)
    }
}

// MARK: - Exam

@MainActor
@Suite("Spec 005 · Exam")
struct ExamTests {

    @Test("AC1: the six new apples, exactly and in order")
    func newApples() {
        let expected = [
            Apple(id: 100, redness: 0.90, size: 0.85),
            Apple(id: 101, redness: 0.10, size: 0.75),
            Apple(id: 102, redness: 0.90, size: 0.25),
            Apple(id: 103, redness: 0.20, size: 0.20),
            Apple(id: 104, redness: 0.75, size: 0.60),
            Apple(id: 105, redness: 0.40, size: 0.30),
        ]
        #expect(Exam.newApples == expected)
        #expect(Exam.newApples.map { $0.isRipe } == [true, false, true, false, true, false])
    }

    @Test("AC3: guesses are the network's predictions, in order", arguments: [UInt64(1), 2026])
    func guesses(seed: UInt64) {
        let net = NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: seed)
        let guesses = Exam.guesses(of: net)
        #expect(guesses.count == 6)
        for (guess, apple) in zip(guesses, Exam.newApples) {
            #expect(guess.apple == apple)
            #expect(guess.ripeProbability == net.predict(apple.features)[0])
        }
        #expect(Exam.score(guesses) == guesses.filter { $0.isCorrect }.count)
    }

    @Test("AC3: guesses on a custom list and score counting")
    func customApplesAndScore() {
        let apples = [Apple(id: 1, redness: 0.9, size: 0.9), Apple(id: 2, redness: 0.1, size: 0.1)]
        let net = pipBrain()
        let guesses = Exam.guesses(of: net, on: apples)
        #expect(guesses.map { $0.apple } == apples)

        let ripe = Apple(id: 3, redness: 0.9, size: 0.9)
        let unripe = Apple(id: 4, redness: 0.1, size: 0.1)
        let mixed = [
            PipGuess(apple: ripe, ripeProbability: 0.9),   // correct
            PipGuess(apple: ripe, ripeProbability: 0.2),   // wrong
            PipGuess(apple: unripe, ripeProbability: 0.1), // correct
            PipGuess(apple: unripe, ripeProbability: 0.7), // wrong
            PipGuess(apple: unripe, ripeProbability: 0.3), // correct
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

    @Test("AC5: unvariedPip is seed 2026 trained 300 epochs at lr 2.0, deterministically")
    func unvariedPip() {
        var expected = pipBrain()
        _ = expected.train(on: Exam.unvariedExamples, learningRate: 2.0, epochs: 300)
        #expect(Exam.unvariedPip() == expected)
        #expect(Exam.unvariedPip() == Exam.unvariedPip())
        #expect(Exam.unvariedPip() != pipBrain())
    }

    @Test("AC6: Unvaried Pip thinks big means ripe and scores 3 of 6")
    func unvariedPipIsFooled() {
        let guesses = Exam.guesses(of: Exam.unvariedPip())
        let byId = Dictionary(uniqueKeysWithValues: guesses.map { ($0.apple.id, $0) })
        #expect(byId[101]?.saysRipe == true)   // big green → wrong
        #expect(byId[102]?.saysRipe == false)  // small red → wrong
        #expect(byId[105]?.saysRipe == true)   // small orange → wrong
        for id in [101, 102, 105] { #expect(byId[id]?.isCorrect == false, "apple \(id)") }
        for id in [100, 103, 104] { #expect(byId[id]?.isCorrect == true, "apple \(id)") }
        #expect(Exam.score(guesses) == 3)
    }

    @Test("AC7: Pip taught all 12 apples truthfully generalises better than Unvaried Pip")
    func goodDataGeneralises() {
        var teaching = TeachingSession(apples: Orchard.teachingBatch(seed: 2026))
        while let apple = teaching.currentApple { teaching.label(ripe: apple.isRipe) }
        var session = TrainingSession(network: pipBrain(), examples: teaching.examples)
        session.trainRound()
        let good = Exam.score(Exam.guesses(of: session.network))
        let bad = Exam.score(Exam.guesses(of: Exam.unvariedPip()))
        #expect(good >= 4)
        #expect(good > bad)
    }

    @Test("Pip's brain has 17 numbers (as the wrap-up says)")
    func seventeenNumbers() {
        let net = pipBrain()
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

    @Test("Pip's sentences are exactly the documented six")
    func sentences() {
        #expect(NextWordModel.pipSentences == [
            "ripe apples are red and big",
            "ripe apples are sweet and big",
            "ripe apples are red and shiny",
            "green apples are small and sour",
            "pip likes red apples",
            "pip sorts apples into baskets",
        ])
    }

    @Test("AC8: after 'and' → big 50%, shiny 25%, sour 25%")
    func afterAnd() {
        let model = NextWordModel(sentences: NextWordModel.pipSentences)
        let guesses = model.guesses(after: "and")
        #expect(guesses == [
            WordGuess(word: "big", probability: 0.5),
            WordGuess(word: "shiny", probability: 0.25),
            WordGuess(word: "sour", probability: 0.25),
        ])
    }

    @Test("AC8: lookup is case-insensitive; end words and unknown words give nothing")
    func caseAndEmpty() {
        let model = NextWordModel(sentences: NextWordModel.pipSentences)
        #expect(model.guesses(after: "AND") == model.guesses(after: "and"))
        #expect(model.guesses(after: "And") == model.guesses(after: "and"))
        #expect(model.guesses(after: "baskets").isEmpty)
        #expect(model.guesses(after: "zebra").isEmpty)
    }

    @Test("AC9: after 'apples' and 'red'")
    func applesAndRed() {
        let model = NextWordModel(sentences: NextWordModel.pipSentences)
        #expect(close(model.guesses(after: "apples"), [("are", 0.8), ("into", 0.2)]))
        #expect(close(model.guesses(after: "red"), [("and", 2.0 / 3.0), ("apples", 1.0 / 3.0)]))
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
        let model = NextWordModel(sentences: NextWordModel.pipSentences)
        for word in ["ripe", "apples", "are", "red", "and", "pip", "green"] {
            let total = model.guesses(after: word).reduce(0) { $0 + $1.probability }
            #expect(abs(total - 1) <= 1e-9, "after \(word)")
        }
        #expect(NextWordModel(sentences: []).guesses(after: "and").isEmpty)
        #expect(NextWordModel(sentences: NextWordModel.pipSentences) == NextWordModel(sentences: NextWordModel.pipSentences))
    }
}
