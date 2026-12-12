import Foundation

/// A help topic Pip can explain in the Train scene's bubble (spec 007 added `oops`, spec 008 adds `brain`).
nonisolated enum HelpTopic: String, CaseIterable, Sendable {
    case brain, oops
}

/// Part of the brain diagram that the view highlights while Pip says a line (spec 008).
nonisolated enum BrainPart: String, CaseIterable, Sendable {
    case inputs, hidden, output, connections
}

/// The exact lines Pip says when explaining Train's parts.
nonisolated enum TrainHelp {
    /// Exact lines Pip says for a topic, in order.
    static func lines(for topic: HelpTopic) -> [String] {
        switch topic {
        case .brain:
            return [
                "This is my brain! Each dot is a neuron, a tiny part that holds a number.",
                "Left dots: the two numbers I see in an apple, how red and how big. Tap an apple to see them.",
                "Middle dots: my thinking. The brighter a dot, the bigger its number.",
                "Right dot: my answer, how sure I am the apple is ripe. Bright means ripe!",
                "Lines are connections. Solid pushes toward ripe, dashed toward not yet. Thicker means stronger.",
                "Training changes the lines a little at each step, until my answers match yours.",
            ]
        case .oops:
            return [
                "See the Oops meter? It shows how wrong my guesses are. Full means very wrong, empty means right!",
                "Each time you press Train, I nudge my lines to agree with you. The oops shrinks and the check marks show where I agree.",
            ]
        }
    }

    /// Topics played, in order, the first time the Train scene opens: brain first, then Oops.
    static let introTopics: [HelpTopic] = [.brain, .oops]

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
