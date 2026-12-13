import Foundation

/// A help topic Pip can explain in the Train scene's bubble (spec 007 added `oops`, spec 008 `brain`, spec 019 `learning`).
nonisolated enum HelpTopic: String, CaseIterable, Sendable {
    case brain, oops, learning
}

/// The four steps of how Pip learns, shown on the brain while the `learning` lines play (spec 019).
nonisolated enum LearningStage: String, CaseIterable, Sendable {
    case guess, check, nudge
    case repeatStage = "repeat"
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
                "Left dots: the two numbers I see in an apple, how red and how damaged.",
                "Middle dots: my thinking. The brighter a dot, the bigger its number.",
                "Right dot: my answer, how sure I am it is a best apple. Bright means best!",
                "Lines are connections. Solid pushes to best, dashed to not best. Thicker is stronger.",
                "Training changes the lines a little at each step, until I pick the same best apples as you.",
            ]
        case .learning:
            return [
                "Here is how I learn, in four steps. Watch my brain!",
                "One, I guess. The two numbers of an apple flow along my lines to my answer.",
                "Two, I check. I compare my answer with yours. The gap between them is my oops.",
                "Three, I nudge. Lines that pushed the wrong way get a little weaker, the others a little stronger.",
                "Four, I repeat. Again and again, on all your apples, until the oops is small!",
            ]
        case .oops:
            return [
                "See the Oops meter? It shows how wrong my guesses are. Full means very wrong, empty means right!",
                "Each Train nudges my lines toward your answers. The oops shrinks; check marks show we agree.",
            ]
        }
    }

    /// Topics played, in order, the first time the Train scene opens: brain, how Pip learns, then Oops.
    static let introTopics: [HelpTopic] = [.brain, .learning, .oops]

    /// Topics the brain "?" replays (spec 019).
    static let brainHelpTopics: [HelpTopic] = [.brain, .learning]

    /// true while this topic is explained with everything else hidden and the brain centred (spec 018).
    static func isFocusMode(for topic: HelpTopic) -> Bool {
        switch topic {
        case .brain, .learning: return true
        case .oops: return false
        }
    }

    /// The learning step shown on `.learning` line `index`: [nil, .guess, .check, .nudge, .repeatStage]; out of range nil.
    static func learningStage(line index: Int) -> LearningStage? {
        let stages: [LearningStage?] = [nil, .guess, .check, .nudge, .repeatStage]
        guard stages.indices.contains(index) else { return nil }
        return stages[index]
    }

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
    /// For `.learning`: [nil, .connections ×4]. For `.oops`: always nil. Out-of-range index: nil.
    static func focus(for topic: HelpTopic, line index: Int) -> BrainPart? {
        switch topic {
        case .brain:
            let parts: [BrainPart?] = [nil, .inputs, .hidden, .output, .connections, .connections]
            guard parts.indices.contains(index) else { return nil }
            return parts[index]
        case .learning:
            let parts: [BrainPart?] = [nil, .connections, .connections, .connections, .connections]
            guard parts.indices.contains(index) else { return nil }
            return parts[index]
        case .oops:
            return nil
        }
    }
}
