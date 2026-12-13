import Foundation

/// One apple Pip can sort. Features are numbers from 0 to 1.
nonisolated struct Apple: Identifiable, Equatable, Sendable {
    let id: Int
    /// 0 (green) … 1 (deep red)
    let redness: Double
    /// 0 (perfect) … 1 (full of holes)
    let damage: Double

    init(id: Int, redness: Double, damage: Double) {
        self.id = id
        self.redness = redness
        self.damage = damage
    }

    /// Truth rule of the orchard: the best apples are red and undamaged, redness - damage > 0.4
    var isBest: Bool { redness - damage > 0.4 }

    /// [redness, damage]
    var features: [Double] { [redness, damage] }

    /// Words, not colour: "Apple: <colour>, <damage word>"
    var spokenDescription: String {
        let colour = redness < 1.0 / 3.0 ? "green" : (redness < 2.0 / 3.0 ? "orange" : "red")
        let damageWord = damage < 1.0 / 3.0 ? "undamaged" : (damage < 2.0 / 3.0 ? "a few holes" : "many holes")
        return "Apple: \(colour), \(damageWord)"
    }
}

nonisolated enum Orchard {
    /// Seed the app uses for the teaching round.
    static let defaultTeachingSeed: UInt64 = 2026

    /// Minimum distance of every teaching apple from the best/not-best line.
    static let teachingMargin = 0.15

    /// 12 apples, ids 0…11 (equal to the index), exactly 6 best and 6 not best, values in [0, 1],
    /// all at least `teachingMargin` away from redness - damage = 0.4. Deterministic per seed.
    /// Best and not-best apples alternate, starting with a best one, so the first six hold 3 + 3 (spec 017).
    /// Inside each kind the order of generation is kept.
    static func teachingBatch(seed: UInt64) -> [Apple] {
        var generator = SeededGenerator(seed: seed)
        let perClass = 6
        var best = 0
        var notBest = 0
        var apples: [Apple] = []
        apples.reserveCapacity(perClass * 2)
        while apples.count < perClass * 2 {
            let redness = (generator.nextUnit() + 1) / 2
            let damage = (generator.nextUnit() + 1) / 2
            guard abs(redness - damage - 0.4) >= teachingMargin else { continue }
            let candidate = Apple(id: apples.count, redness: redness, damage: damage)
            if candidate.isBest {
                guard best < perClass else { continue }
                best += 1
            } else {
                guard notBest < perClass else { continue }
                notBest += 1
            }
            apples.append(candidate)
        }
        let bestApples = apples.filter { $0.isBest }
        let notBestApples = apples.filter { !$0.isBest }
        return (0..<perClass * 2).map { index in
            let source = index.isMultiple(of: 2) ? bestApples[index / 2] : notBestApples[index / 2]
            return Apple(id: index, redness: source.redness, damage: source.damage)
        }
    }
}

/// An apple plus the answer the player taught.
nonisolated struct LabelledApple: Equatable, Sendable {
    let apple: Apple
    let saidBest: Bool

    init(apple: Apple, saidBest: Bool) {
        self.apple = apple
        self.saidBest = saidBest
    }

    /// saidBest == apple.isBest
    var isCorrect: Bool { saidBest == apple.isBest }
}

/// The player teaching Pip, one apple at a time.
nonisolated struct TeachingSession: Equatable, Sendable {
    static let minimumExamples = 6

    private(set) var apples: [Apple]
    private(set) var labelled: [LabelledApple] = []

    init(apples: [Apple]) {
        self.apples = apples
    }

    /// First apple not labelled yet; nil when all are labelled.
    var currentApple: Apple? {
        labelled.count < apples.count ? apples[labelled.count] : nil
    }

    /// Labels currentApple and moves on. Does nothing if currentApple is nil.
    mutating func label(best: Bool) {
        guard let apple = currentApple else { return }
        labelled.append(LabelledApple(apple: apple, saidBest: best))
    }

    /// Removes the last label (that apple becomes current again). Does nothing if none.
    mutating func undo() {
        guard !labelled.isEmpty else { return }
        labelled.removeLast()
    }

    var canTrain: Bool { labelled.count >= Self.minimumExamples }
    var isFinished: Bool { currentApple == nil }
    var mistakeCount: Int { labelled.count { !$0.isCorrect } }

    /// One TrainingExample per labelled apple, in order.
    var examples: [TrainingExample] {
        labelled.map { TrainingExample(input: $0.apple.features, target: [$0.saidBest ? 1 : 0]) }
    }
}
