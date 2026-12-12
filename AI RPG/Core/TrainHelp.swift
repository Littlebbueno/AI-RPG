import Foundation

/// A help topic Wally can explain in the Train scene's bubble (spec 007 added `oops`, spec 008 adds `brain`).
nonisolated enum HelpTopic: String, CaseIterable, Sendable {
    case brain, oops
}

/// Part of the brain diagram that the view highlights while Wally says a line (spec 008).
nonisolated enum BrainPart: String, CaseIterable, Sendable {
    case inputs, hidden, output, connections
}

/// The exact lines Wally says when explaining Train's parts.
nonisolated enum TrainHelp {
    /// Exact lines Wally says for a topic, in order.
    static func lines(for topic: HelpTopic) -> [String] {
        switch topic {
        case .brain:
            return [
                "This is my brain! Each dot is a neuron, a tiny part that holds a number.",
                "Left dots: what I see in a tomato. How red it is, how big it is and how many holes it has.",
                "Middle dots: my thinking. Each one mixes red, size and holes in its own way.",
                "Right dot: my answer. When it glows, I say good!",
                "Lines are connections. Thicker means stronger. Solid pushes toward good, dashed toward bad.",
                "Training changes the lines a little at each step, until my answers match yours.",
            ]
        case .oops:
            return [
                "See the Oops meter? It shows how wrong my guesses are. Full means very wrong, empty means right!",
                "Each time you press Train, I guess, check my mistakes and nudge my brain. The oops should shrink!",
            ]
        }
    }

    /// Topics played, in order, the first time the Train scene opens: brain first, then Oops.
    static let introTopics: [HelpTopic] = [.brain, .oops]

    /// Index of the first line of each topic in `topics` played in order (Wally poses happy on these).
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

    /// The part highlighted while line `index` of `topic` shows; nil = no highlight.
    /// For `.brain`: [nil, .inputs, .hidden, .output, .connections, .connections].
    /// For `.oops`: always nil. Out-of-range index: nil.
    static func focus(for topic: HelpTopic, line index: Int) -> BrainPart? {
        switch topic {
        case .brain:
            let parts: [BrainPart?] = [nil, .inputs, .hidden, .output, .connections, .connections]
            guard parts.indices.contains(index) else { return nil }
            return parts[index]
        case .oops:
            return nil
        }
    }
}
