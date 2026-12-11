import Foundation

/// One apple Pip can sort. Features are numbers from 0 to 1.
nonisolated struct Apple: Identifiable, Equatable, Sendable {
    let id: Int
    /// 0 (green) … 1 (deep red)
    let redness: Double
    /// 0 (tiny) … 1 (big)
    let size: Double

    init(id: Int, redness: Double, size: Double) {
        self.id = id
        self.redness = redness
        self.size = size
    }

    /// Truth rule of the orchard: redness + size > 1.0
    var isRipe: Bool { redness + size > 1.0 }

    /// [redness, size]
    var features: [Double] { [redness, size] }

    /// Words, not colour: "Apple: <colour>, <size>"
    var spokenDescription: String {
        let colour = redness < 1.0 / 3.0 ? "green" : (redness < 2.0 / 3.0 ? "orange" : "red")
        let sizeWord = size < 1.0 / 3.0 ? "small" : (size < 2.0 / 3.0 ? "medium" : "big")
        return "Apple: \(colour), \(sizeWord)"
    }
}

nonisolated enum Orchard {
    /// Seed the app uses for the teaching round.
    static let defaultTeachingSeed: UInt64 = 2026

    /// Minimum distance of every teaching apple from the ripe/not-ripe line.
    static let teachingMargin = 0.15

    /// 12 apples, ids 0…11, exactly 6 ripe and 6 not ripe, values in [0, 1],
    /// all at least `teachingMargin` away from redness + size = 1. Deterministic per seed.
    static func teachingBatch(seed: UInt64) -> [Apple] {
        var generator = SeededGenerator(seed: seed)
        let perClass = 6
        var ripe = 0
        var notRipe = 0
        var apples: [Apple] = []
        apples.reserveCapacity(perClass * 2)
        while apples.count < perClass * 2 {
            let redness = (generator.nextUnit() + 1) / 2
            let size = (generator.nextUnit() + 1) / 2
            guard abs(redness + size - 1.0) >= teachingMargin else { continue }
            let candidate = Apple(id: apples.count, redness: redness, size: size)
            if candidate.isRipe {
                guard ripe < perClass else { continue }
                ripe += 1
            } else {
                guard notRipe < perClass else { continue }
                notRipe += 1
            }
            apples.append(candidate)
        }
        return apples
    }
}

/// An apple plus the answer the player taught.
nonisolated struct LabelledApple: Equatable, Sendable {
    let apple: Apple
    let saidRipe: Bool

    init(apple: Apple, saidRipe: Bool) {
        self.apple = apple
        self.saidRipe = saidRipe
    }

    /// saidRipe == apple.isRipe
    var isCorrect: Bool { saidRipe == apple.isRipe }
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
    mutating func label(ripe: Bool) {
        guard let apple = currentApple else { return }
        labelled.append(LabelledApple(apple: apple, saidRipe: ripe))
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
        labelled.map { TrainingExample(input: $0.apple.features, target: [$0.saidRipe ? 1 : 0]) }
    }
}
