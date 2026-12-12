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

/// Which scene the player is on, plus what Wally has been taught.
@Observable @MainActor
final class GameFlow {
    private(set) var stage: GameStage
    var teaching: TeachingSession
    var brain: NeuralNetwork
    private(set) var training: TrainingSession?
    /// false on a new GameFlow. Not reset by restart(): the intro plays once per app launch.
    private(set) var hasSeenTrainIntro: Bool

    func markTrainIntroSeen() {
        hasSeenTrainIntro = true
    }

    static func freshTeaching() -> TeachingSession {
        TeachingSession(tomatoes: TomatoField.teachingBatch(seed: TomatoField.defaultTeachingSeed))
    }

    static func freshBrain() -> NeuralNetwork {
        NeuralNetwork(inputCount: 3, hiddenCount: 4, outputCount: 1, seed: 2026)
    }

    init(stage: GameStage = .title, hasSeenTrainIntro: Bool = false) {
        self.stage = stage
        self.hasSeenTrainIntro = hasSeenTrainIntro
        teaching = Self.freshTeaching()
        brain = Self.freshBrain()
        if stage == .train { beginTraining() }
    }

    /// Moves to the next stage in declaration order. At .wrapUp it stays at .wrapUp.
    func advance() {
        if let next = GameStage(rawValue: stage.rawValue + 1) {
            stage = next
            if next == .train { beginTraining() }
        }
    }

    /// Prepares a training run from what Wally was taught. With fewer than the minimum labels,
    /// first labels the next tomatoes truthfully until there are exactly `minimumExamples`.
    func beginTraining() {
        while teaching.labelled.count < TeachingSession.minimumExamples, let tomato = teaching.currentTomato {
            teaching.label(ripe: tomato.isRipe)
        }
        training = TrainingSession(network: brain, examples: teaching.examples)
    }

    /// Runs one full round and copies the trained network into `brain`.
    func trainRound() {
        guard var session = training else { return }
        session.trainRound()
        setTraining(session)
    }

    /// Replaces the session (used by the view's tick-by-tick animation) and keeps `brain` in sync.
    func setTraining(_ session: TrainingSession) {
        training = session
        brain = session.network
    }

    /// Back to .title, with a fresh teaching round and an untrained brain. Keeps `hasSeenTrainIntro`.
    func restart() {
        stage = .title
        teaching = Self.freshTeaching()
        brain = Self.freshBrain()
        training = nil
    }
}
