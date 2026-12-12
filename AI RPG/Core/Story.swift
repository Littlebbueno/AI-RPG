import Foundation

/// Who is talking in a story line.
nonisolated enum Speaker: String, Sendable {
    case gohan, wally

    /// Shown on the name tab of the speech bubble.
    var displayName: String {
        switch self {
        case .gohan: "GOHAN"
        case .wally: "WALLY"
        }
    }

    /// Accessibility label of the speaker's portrait.
    var portraitLabel: String {
        switch self {
        case .gohan: "Gohan, an old farmer"
        case .wally: "Wally, a tiny robot"
        }
    }
}

/// The three backdrops of the opening story, in play order.
nonisolated enum StoryScene: String, CaseIterable, Sendable {
    case sunset, night, morning
}

/// One line of the opening story: who says it, on which backdrop.
nonisolated struct StoryLine: Equatable, Sendable {
    let speaker: Speaker
    let scene: StoryScene
    let text: String
}

nonisolated enum Story {
    /// The opening story shown after Start (spec 012). Exactly seven lines.
    static let opening: [StoryLine] = [
        StoryLine(speaker: .gohan, scene: .sunset, text: "So many tomatoes this year… and my old back is so slow."),
        StoryLine(speaker: .gohan, scene: .sunset, text: "Sorting good tomatoes from bad ones takes me all day."),
        StoryLine(speaker: .gohan, scene: .night, text: "I have an idea! A little robot could sort them for me."),
        StoryLine(speaker: .gohan, scene: .night, text: "A few screws, a tiny brain… and there!"),
        StoryLine(speaker: .wally, scene: .morning, text: "Beep! Hello? My brain is brand new. I know nothing yet."),
        StoryLine(speaker: .gohan, scene: .morning, text: "Good morning, Wally! Let's pick good tomatoes to teach you."),
        StoryLine(speaker: .gohan, scene: .morning, text: "Will you help me choose? Wally learns from examples."),
    ]
}
