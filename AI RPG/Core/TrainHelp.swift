import Foundation

/// A help topic Pip can explain in the Train scene's bubble (spec 007; spec 008 adds `brain`).
nonisolated enum HelpTopic: String, CaseIterable, Sendable {
    case oops
}

/// The exact lines Pip says when explaining Train's parts.
nonisolated enum TrainHelp {
    /// Exact lines Pip says for a topic, in order.
    static func lines(for topic: HelpTopic) -> [String] {
        switch topic {
        case .oops:
            return [
                "See the Oops meter? It shows how wrong my guesses are. Full means very wrong, empty means right!",
                "Each time you press Train, I guess, check my mistakes and nudge my brain. The oops should shrink!",
            ]
        }
    }

    /// Topics played, in order, the first time the Train scene opens. This spec: [.oops].
    static let introTopics: [HelpTopic] = [.oops]

    /// Index of the first line of each topic in `topics` played in order (Pip poses happy on these).
    static func lineStarts(for topics: [HelpTopic]) -> Set<Int> {
        var starts = Set<Int>()
        var offset = 0
        for topic in topics {
            starts.insert(offset)
            offset += lines(for: topic).count
        }
        return starts
    }

    /// `introTopics.flatMap { lines(for:) }`.
    static var introLines: [String] { introTopics.flatMap { lines(for: $0) } }
}
