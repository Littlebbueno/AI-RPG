import Foundation

/// Pip's answer for one apple it has never seen.
nonisolated struct PipGuess: Equatable, Sendable {
    let apple: Apple
    /// network.predict(apple.features)[0]
    let bestProbability: Double

    init(apple: Apple, bestProbability: Double) {
        self.apple = apple
        self.bestProbability = bestProbability
    }

    var saysBest: Bool { bestProbability >= 0.5 }
    var isCorrect: Bool { saysBest == apple.isBest }
    /// Whole percent of confidence in its answer.
    var confidencePercent: Int { Int(((saysBest ? bestProbability : 1 - bestProbability) * 100).rounded()) }
}

/// The test on new apples, plus the "bad data" Pip that only ever saw red apples.
nonisolated enum Exam {
    static let newApples: [Apple] = [
        Apple(id: 100, redness: 0.90, damage: 0.05),
        Apple(id: 101, redness: 0.90, damage: 0.70),
        Apple(id: 102, redness: 0.10, damage: 0.05),
        Apple(id: 103, redness: 0.20, damage: 0.80),
        Apple(id: 104, redness: 0.75, damage: 0.20),
        Apple(id: 105, redness: 0.40, damage: 0.30),
    ]

    static func guesses(of network: NeuralNetwork, on apples: [Apple] = newApples) -> [PipGuess] {
        apples.map { PipGuess(apple: $0, bestProbability: network.predict($0.features)[0]) }
    }

    static func score(_ guesses: [PipGuess]) -> Int {
        guesses.count { $0.isCorrect }
    }

    static let unvariedExamples: [TrainingExample] = [
        TrainingExample(input: [0.85, 0.05], target: [1]),
        TrainingExample(input: [0.80, 0.15], target: [1]),
        TrainingExample(input: [0.90, 0.10], target: [1]),
        TrainingExample(input: [0.85, 0.70], target: [0]),
        TrainingExample(input: [0.80, 0.85], target: [0]),
        TrainingExample(input: [0.90, 0.60], target: [0]),
    ]

    static func unvariedPip() -> NeuralNetwork {
        var network = NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 2026)
        _ = network.train(on: unvariedExamples, learningRate: 2.0, epochs: 300)
        return network
    }
}

nonisolated struct WordGuess: Equatable, Sendable {
    let word: String
    let probability: Double
}

/// A tiny, honest next-word model: counts which word followed which in a few sentences.
nonisolated struct NextWordModel: Equatable, Sendable {
    /// counts[word][next] = how often `next` came right after `word`.
    private let counts: [String: [String: Int]]

    init(sentences: [String]) {
        var counts: [String: [String: Int]] = [:]
        for sentence in sentences {
            let words = sentence.lowercased().split(separator: " ").map(String.init)
            guard words.count > 1 else { continue }
            for (word, next) in zip(words, words.dropFirst()) {
                counts[word, default: [:]][next, default: 0] += 1
            }
        }
        self.counts = counts
    }

    func guesses(after word: String) -> [WordGuess] {
        guard let following = counts[word.lowercased()] else { return [] }
        let total = Double(following.values.reduce(0, +))
        guard total > 0 else { return [] }
        return following
            .map { WordGuess(word: $0.key, probability: Double($0.value) / total) }
            .sorted { $0.probability != $1.probability ? $0.probability > $1.probability : $0.word < $1.word }
    }

    static let pipSentences: [String] = [
        "best apples are red and clean",
        "best apples are sweet and clean",
        "best apples are red and shiny",
        "green apples are hard and sour",
        "pip likes red apples",
        "pip sorts apples into baskets",
    ]
}
