import Foundation

/// One tomato Wally can sort. Features are numbers from 0 to 1.
nonisolated struct Tomato: Identifiable, Equatable, Sendable {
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

    /// Words, not colour: "Tomato: <colour>, <size>"
    var spokenDescription: String {
        let colour = redness < 1.0 / 3.0 ? "green" : (redness < 2.0 / 3.0 ? "orange" : "red")
        let sizeWord = size < 1.0 / 3.0 ? "small" : (size < 2.0 / 3.0 ? "medium" : "big")
        return "Tomato: \(colour), \(sizeWord)"
    }
}

nonisolated enum TomatoField {
    /// Seed the app uses for the teaching round.
    static let defaultTeachingSeed: UInt64 = 2026

    /// Minimum distance of every teaching tomato from the ripe/not-ripe line.
    static let teachingMargin = 0.15

    /// 12 tomatoes, ids 0…11, exactly 6 ripe and 6 not ripe, values in [0, 1],
    /// all at least `teachingMargin` away from redness + size = 1. Deterministic per seed.
    static func teachingBatch(seed: UInt64) -> [Tomato] {
        var generator = SeededGenerator(seed: seed)
        let perClass = 6
        var ripe = 0
        var notRipe = 0
        var tomatoes: [Tomato] = []
        tomatoes.reserveCapacity(perClass * 2)
        while tomatoes.count < perClass * 2 {
            let redness = (generator.nextUnit() + 1) / 2
            let size = (generator.nextUnit() + 1) / 2
            guard abs(redness + size - 1.0) >= teachingMargin else { continue }
            let candidate = Tomato(id: tomatoes.count, redness: redness, size: size)
            if candidate.isRipe {
                guard ripe < perClass else { continue }
                ripe += 1
            } else {
                guard notRipe < perClass else { continue }
                notRipe += 1
            }
            tomatoes.append(candidate)
        }
        return tomatoes
    }
}

/// A tomato plus the answer the player taught.
nonisolated struct LabelledTomato: Equatable, Sendable {
    let tomato: Tomato
    let saidRipe: Bool

    init(tomato: Tomato, saidRipe: Bool) {
        self.tomato = tomato
        self.saidRipe = saidRipe
    }

    /// saidRipe == tomato.isRipe
    var isCorrect: Bool { saidRipe == tomato.isRipe }
}

/// The player teaching Wally, one tomato at a time.
nonisolated struct TeachingSession: Equatable, Sendable {
    static let minimumExamples = 6

    private(set) var tomatoes: [Tomato]
    private(set) var labelled: [LabelledTomato] = []

    init(tomatoes: [Tomato]) {
        self.tomatoes = tomatoes
    }

    /// First tomato not labelled yet; nil when all are labelled.
    var currentTomato: Tomato? {
        labelled.count < tomatoes.count ? tomatoes[labelled.count] : nil
    }

    /// Labels currentTomato and moves on. Does nothing if currentTomato is nil.
    mutating func label(ripe: Bool) {
        guard let tomato = currentTomato else { return }
        labelled.append(LabelledTomato(tomato: tomato, saidRipe: ripe))
    }

    /// Removes the last label (that tomato becomes current again). Does nothing if none.
    mutating func undo() {
        guard !labelled.isEmpty else { return }
        labelled.removeLast()
    }

    var canTrain: Bool { labelled.count >= Self.minimumExamples }
    var isFinished: Bool { currentTomato == nil }
    var mistakeCount: Int { labelled.count { !$0.isCorrect } }

    /// One TrainingExample per labelled tomato, in order.
    var examples: [TrainingExample] {
        labelled.map { TrainingExample(input: $0.tomato.features, target: [$0.saidRipe ? 1 : 0]) }
    }
}
