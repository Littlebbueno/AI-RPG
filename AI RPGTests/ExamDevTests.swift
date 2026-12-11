import Testing
@testable import AI_RPG

/// Developer smoke tests for spec 005 (QA owns the full blind suite).
@MainActor
struct ExamDevTests {
    @Test func newApplesAreFixed() {
        let a = Exam.newApples
        #expect(a.map(\.id) == [100, 101, 102, 103, 104, 105])
        #expect(a.map(\.redness) == [0.90, 0.10, 0.90, 0.20, 0.75, 0.40])
        #expect(a.map(\.size) == [0.85, 0.75, 0.25, 0.20, 0.60, 0.30])
        #expect(a.map(\.isRipe) == [true, false, true, false, true, false])
    }

    @Test func pipGuessRules() {
        let ripe = Exam.newApples[0]
        let sure = PipGuess(apple: ripe, ripeProbability: 0.92)
        #expect(sure.saysRipe && sure.isCorrect && sure.confidencePercent == 92)
        let wrong = PipGuess(apple: ripe, ripeProbability: 0.3)
        #expect(!wrong.saysRipe && !wrong.isCorrect && wrong.confidencePercent == 70)
        #expect(PipGuess(apple: ripe, ripeProbability: 0.5).saysRipe)
    }

    @Test func guessesFollowTheNetwork() {
        let net = GameFlow.freshBrain()
        let g = Exam.guesses(of: net)
        #expect(g.count == 6)
        for (guess, apple) in zip(g, Exam.newApples) {
            #expect(guess.apple == apple)
            #expect(guess.ripeProbability == net.predict(apple.features)[0])
        }
        #expect(Exam.score(g) == g.filter(\.isCorrect).count)
    }

    @Test func unvariedPipIsDeterministicAndFooled() {
        #expect(Exam.unvariedExamples.map(\.input) == [[0.85, 0.90], [0.80, 0.65], [0.90, 0.45], [0.85, 0.05], [0.80, 0.10], [0.90, 0.00]])
        #expect(Exam.unvariedExamples.map(\.target) == [[1], [1], [1], [0], [0], [0]])
        var expected = NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 2026)
        _ = expected.train(on: Exam.unvariedExamples, learningRate: 2.0, epochs: 300)
        #expect(Exam.unvariedPip() == expected)
        #expect(Exam.unvariedPip() == Exam.unvariedPip())

        let g = Exam.guesses(of: Exam.unvariedPip())
        #expect(g[1].saysRipe && !g[1].isCorrect)
        #expect(!g[2].saysRipe && !g[2].isCorrect)
        #expect(g[5].saysRipe && !g[5].isCorrect)
        #expect(g[0].isCorrect && g[3].isCorrect && g[4].isCorrect)
        #expect(Exam.score(g) == 3)
    }

    @Test func variedPipBeatsUnvariedPip() {
        let examples = Orchard.teachingBatch(seed: 2026).map { TrainingExample(input: $0.features, target: [$0.isRipe ? 1 : 0]) }
        #expect(examples.count == 12)
        var session = TrainingSession(network: GameFlow.freshBrain(), examples: examples)
        session.trainRound()
        let score = Exam.score(Exam.guesses(of: session.network))
        #expect(score >= 4)
        #expect(score > Exam.score(Exam.guesses(of: Exam.unvariedPip())))
    }

    @Test func nextWordGuesses() {
        let model = NextWordModel(sentences: NextWordModel.pipSentences)
        #expect(model.guesses(after: "and") == [WordGuess(word: "big", probability: 0.5),
                                                WordGuess(word: "shiny", probability: 0.25),
                                                WordGuess(word: "sour", probability: 0.25)])
        #expect(model.guesses(after: "AND") == model.guesses(after: "and"))
        #expect(model.guesses(after: "baskets").isEmpty)
        #expect(model.guesses(after: "zebra").isEmpty)

        let apples = model.guesses(after: "apples")
        #expect(apples.map(\.word) == ["are", "into"])
        #expect(abs(apples[0].probability - 0.8) < 1e-9 && abs(apples[1].probability - 0.2) < 1e-9)
        let red = model.guesses(after: "red")
        #expect(red.map(\.word) == ["and", "apples"])
        #expect(abs(red[0].probability - 2.0 / 3.0) < 1e-9 && abs(red[1].probability - 1.0 / 3.0) < 1e-9)
    }
}
