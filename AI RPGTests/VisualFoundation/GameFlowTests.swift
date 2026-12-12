//
//  GameFlowTests.swift
//  AI RPGTests
//
//  Spec 002 · Visual foundation + title screen. Acceptance criteria 6–7.
//  Written blind from docs/specs/002-visual-foundation-title.md.
//

import Testing
@testable import AI_RPG

@MainActor
@Suite("Spec 002 · GameStage and GameFlow")
struct GameFlowTests {

    @Test("GameStage cases are in story order")
    func stageOrder() {
        #expect(GameStage.allCases == [.title, .teach, .train, .test, .wrapUp])
        #expect(GameStage.allCases.map(\.rawValue) == [0, 1, 2, 3, 4])
    }

    @Test("AC6: starts at .title and advances in order, staying at .wrapUp")
    func advanceOrder() {
        let flow = GameFlow()
        #expect(flow.stage == .title)
        var visited: [GameStage] = []
        for _ in 0..<4 {
            flow.advance()
            visited.append(flow.stage)
        }
        #expect(visited == [.teach, .train, .test, .wrapUp])
        flow.advance()
        #expect(flow.stage == .wrapUp)
        flow.advance()
        #expect(flow.stage == .wrapUp)
    }

    @Test("AC7: init(stage:) starts at the given stage")
    func initWithStage() {
        #expect(GameFlow(stage: .train).stage == .train)
        for stage in GameStage.allCases {
            #expect(GameFlow(stage: stage).stage == stage)
        }
    }

    @Test("AC7: restart() returns to .title from any stage", arguments: GameStage.allCases)
    func restartFromAnyStage(stage: GameStage) {
        let flow = GameFlow(stage: stage)
        flow.restart()
        #expect(flow.stage == .title)
        flow.advance()
        #expect(flow.stage == .teach)
    }

    @Test("advance() from a middle stage goes to the next one")
    func advanceFromMiddle() {
        let flow = GameFlow(stage: .train)
        flow.advance()
        #expect(flow.stage == .test)
    }
}
