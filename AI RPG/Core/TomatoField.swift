import Foundation

/// One tomato Wally can sort. Features are numbers from 0 to 1.
nonisolated struct Tomato: Identifiable, Equatable, Sendable {
    /// Holes below this are "no holes"; a tomato with this many holes or more is bad.
    static let holesLimit = 1.0 / 3.0

    let id: Int
    /// 0 (green) … 1 (deep red)
    let redness: Double
    /// 0 (tiny) … 1 (big)
    let size: Double
    /// 0 (none) … 1 (many)
    let holes: Double

    init(id: Int, redness: Double, size: Double, holes: Double = 0) {
        self.id = id
        self.redness = redness
        self.size = size
        self.holes = holes
    }

    /// "Good" tomato: redness + size > 1.0 and holes < 1/3. (The name stays from the old
    /// ripe/not-ripe wording; the player sees Good / Bad.)
    var isRipe: Bool { redness + size > 1.0 && holes < Tomato.holesLimit }

    /// [redness, size, holes]
    var features: [Double] { [redness, size, holes] }

    /// Words, not colour: "Tomato: <colour>, <size>, <holes>"
    var spokenDescription: String {
        let colour = redness < 1.0 / 3.0 ? "green" : (redness < 2.0 / 3.0 ? "orange" : "red")
        let sizeWord = size < 1.0 / 3.0 ? "small" : (size < 2.0 / 3.0 ? "medium" : "big")
        let holesWord = holes < 1.0 / 3.0 ? "no holes" : (holes < 2.0 / 3.0 ? "some holes" : "many holes")
        return "Tomato: \(colour), \(sizeWord), \(holesWord)"
    }
}

nonisolated enum TomatoField {
    /// Seed the app uses for the teaching round.
    static let defaultTeachingSeed: UInt64 = 2026

    /// Minimum distance of every teaching tomato from the colour line and from the holes limit.
    static let teachingMargin = 0.15

    private enum Slot { case good, holey, clean }

    /// Kinds in id order: good, beautiful but holey, clean but wrong colour/size.
    private static let slots: [Slot] = [.good, .holey, .good, .clean, .good, .holey,
                                        .clean, .good, .holey, .good, .clean, .good]

    /// 12 tomatoes, ids 0…11, values in [0, 1], 6 good and 6 bad, every one at least
    /// `teachingMargin` away from the colour line and the holes limit. Deterministic per seed.
    static func teachingBatch(seed: UInt64) -> [Tomato] {
        var generator = SeededGenerator(seed: seed)
        let margin = teachingMargin
        var tomatoes: [Tomato] = []
        tomatoes.reserveCapacity(slots.count)
        for slot in slots {
            while true {
                let redness = (generator.nextUnit() + 1) / 2
                let size = (generator.nextUnit() + 1) / 2
                let holes = (generator.nextUnit() + 1) / 2
                let colour = redness + size
                guard abs(colour - 1.0) >= margin else { continue }
                let accepted: Bool
                switch slot {
                case .good: accepted = colour > 1 && holes <= Tomato.holesLimit - margin
                case .clean: accepted = colour < 1 && holes <= Tomato.holesLimit - margin
                case .holey: accepted = colour > 1 && holes >= Tomato.holesLimit + margin
                }
                if accepted {
                    tomatoes.append(Tomato(id: tomatoes.count, redness: redness, size: size, holes: holes))
                    break
                }
            }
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
