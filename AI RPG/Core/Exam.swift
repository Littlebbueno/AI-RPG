import Foundation

/// Wally's answer for one tomato it has never seen.
nonisolated struct WallyGuess: Equatable, Sendable {
    let tomato: Tomato
    /// network.predict(tomato.features)[0]
    let ripeProbability: Double

    init(tomato: Tomato, ripeProbability: Double) {
        self.tomato = tomato
        self.ripeProbability = ripeProbability
    }

    var saysRipe: Bool { ripeProbability >= 0.5 }
    var isCorrect: Bool { saysRipe == tomato.isRipe }
    /// Whole percent of confidence in its answer.
    var confidencePercent: Int { Int(((saysRipe ? ripeProbability : 1 - ripeProbability) * 100).rounded()) }
}

/// The test on new tomatoes, plus the "bad data" Wally that only ever saw red tomatoes.
nonisolated enum Exam {
    static let newTomatoes: [Tomato] = [
        Tomato(id: 100, redness: 0.90, size: 0.85),
        Tomato(id: 101, redness: 0.10, size: 0.75),
        Tomato(id: 102, redness: 0.90, size: 0.25),
        Tomato(id: 103, redness: 0.20, size: 0.20),
        Tomato(id: 104, redness: 0.75, size: 0.60),
        Tomato(id: 105, redness: 0.40, size: 0.30),
    ]

    static func guesses(of network: NeuralNetwork, on tomatoes: [Tomato] = newTomatoes) -> [WallyGuess] {
        tomatoes.map { WallyGuess(tomato: $0, ripeProbability: network.predict($0.features)[0]) }
    }

    static func score(_ guesses: [WallyGuess]) -> Int {
        guesses.count { $0.isCorrect }
    }

    static let unvariedExamples: [TrainingExample] = [
        TrainingExample(input: [0.85, 0.90], target: [1]),
        TrainingExample(input: [0.80, 0.65], target: [1]),
        TrainingExample(input: [0.90, 0.45], target: [1]),
        TrainingExample(input: [0.85, 0.05], target: [0]),
        TrainingExample(input: [0.80, 0.10], target: [0]),
        TrainingExample(input: [0.90, 0.00], target: [0]),
    ]

    static func unvariedWally() -> NeuralNetwork {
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

    static let wallySentences: [String] = [
        "ripe tomatoes are red and big",
        "ripe tomatoes are sweet and big",
        "ripe tomatoes are red and shiny",
        "green tomatoes are small and sour",
        "wally likes red tomatoes",
        "wally sorts tomatoes into baskets",
    ]
}
