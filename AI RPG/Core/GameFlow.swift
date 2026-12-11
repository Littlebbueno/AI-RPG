import Foundation
import Observation

/// The story beats, in play order.
nonisolated enum GameStage: Int, CaseIterable, Sendable {
    case title, teach, train, test, wrapUp
}

/// Which scene the player is on.
@Observable @MainActor
final class GameFlow {
    private(set) var stage: GameStage

    init(stage: GameStage = .title) {
        self.stage = stage
    }

    /// Moves to the next stage in declaration order. At .wrapUp it stays at .wrapUp.
    func advance() {
        if let next = GameStage(rawValue: stage.rawValue + 1) {
            stage = next
        }
    }

    /// Back to .title.
    func restart() {
        stage = .title
    }
}
