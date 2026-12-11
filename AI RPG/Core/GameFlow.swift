import Foundation
import Observation

/// The story beats, in play order.
nonisolated enum GameStage: Int, CaseIterable, Sendable {
    case title, teach, train, test, wrapUp

    /// Name used by the `-startStage` launch argument.
    var launchName: String {
        switch self {
        case .title: "title"
        case .teach: "teach"
        case .train: "train"
        case .test: "test"
        case .wrapUp: "wrapUp"
        }
    }

    init?(launchName: String) {
        guard let match = Self.allCases.first(where: { $0.launchName == launchName }) else { return nil }
        self = match
    }

    /// Stage requested with `-startStage <name>` in the launch arguments, if any.
    static func fromLaunchArguments(_ arguments: [String]) -> GameStage? {
        guard let index = arguments.firstIndex(of: "-startStage"), index + 1 < arguments.count else { return nil }
        return GameStage(launchName: arguments[index + 1])
    }
}

/// Which scene the player is on, plus what Pip has been taught.
@Observable @MainActor
final class GameFlow {
    private(set) var stage: GameStage
    var teaching: TeachingSession
    var brain: NeuralNetwork

    static func freshTeaching() -> TeachingSession {
        TeachingSession(apples: Orchard.teachingBatch(seed: Orchard.defaultTeachingSeed))
    }

    static func freshBrain() -> NeuralNetwork {
        NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 2026)
    }

    init(stage: GameStage = .title) {
        self.stage = stage
        teaching = Self.freshTeaching()
        brain = Self.freshBrain()
    }

    /// Moves to the next stage in declaration order. At .wrapUp it stays at .wrapUp.
    func advance() {
        if let next = GameStage(rawValue: stage.rawValue + 1) {
            stage = next
        }
    }

    /// Back to .title, with a fresh teaching round and an untrained brain.
    func restart() {
        stage = .title
        teaching = Self.freshTeaching()
        brain = Self.freshBrain()
    }
}
