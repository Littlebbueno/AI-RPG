//
//  TrainHelpTests.swift
//  AI RPGTests
//
//  Spec 007 · Explain the Oops meter. Acceptance criteria 1–3.
//  Written blind from docs/specs/007-oops-meter-help.md.
//

import Testing
@testable import AI_RPG

@MainActor
@Suite("Spec 007 · TrainHelp")
struct TrainHelpTests {

    static let oopsLines = [
        "See the Oops meter? It shows how wrong my guesses are. Full means very wrong, empty means right!",
        "Each time you press Train, I nudge my lines to agree with you. The oops shrinks and the check marks show where I agree.",
    ]

    @Test("AC1: lines(for: .oops) are the 2 exact lines, in order")
    func oopsLines() {
        #expect(TrainHelp.lines(for: .oops) == Self.oopsLines)
    }

    @Test("AC1: lines(for:) is stable across calls")
    func linesAreStable() {
        #expect(TrainHelp.lines(for: .oops) == TrainHelp.lines(for: .oops))
    }

    @Test("Every topic has at least one non-empty line")
    func everyTopicHasLines() {
        for topic in HelpTopic.allCases {
            let lines = TrainHelp.lines(for: topic)
            #expect(!lines.isEmpty, "no lines for \(topic)")
            #expect(lines.allSatisfy { !$0.isEmpty }, "empty line for \(topic)")
        }
    }

    @Test("HelpTopic.oops raw value is \"oops\"")
    func oopsRawValue() {
        #expect(HelpTopic.oops.rawValue == "oops")
        #expect(HelpTopic(rawValue: "oops") == .oops)
    }

    @Test("AC2: introTopics contains .oops")
    func introTopicsContainOops() {
        #expect(TrainHelp.introTopics.contains(.oops))
    }

    @Test("AC2: introLines is introTopics flat-mapped to their lines")
    func introLinesComposition() {
        let expected = TrainHelp.introTopics.flatMap { TrainHelp.lines(for: $0) }
        #expect(TrainHelp.introLines == expected)
    }

    @Test("AC2: introLines contains the .oops lines consecutively, in order")
    func introLinesContainOopsInOrder() throws {
        let intro = TrainHelp.introLines
        let start = try #require(intro.firstIndex(of: Self.oopsLines[0]))
        #expect(start + 1 < intro.count)
        #expect(Array(intro[start..<min(start + 2, intro.count)]) == Self.oopsLines)
    }

    @Test("introTopics has no repeated topic")
    func introTopicsUnique() {
        #expect(Set(TrainHelp.introTopics).count == TrainHelp.introTopics.count)
    }
}

@MainActor
@Suite("Spec 007 · GameFlow train intro")
struct GameFlowTrainIntroTests {

    @Test("AC3: a new GameFlow has not seen the Train intro")
    func newFlow() {
        #expect(GameFlow().hasSeenTrainIntro == false)
    }

    @Test("AC3: a new GameFlow at any stage has not seen the Train intro", arguments: GameStage.allCases)
    func newFlowAtStage(stage: GameStage) {
        #expect(GameFlow(stage: stage).hasSeenTrainIntro == false)
    }

    @Test("AC3: markTrainIntroSeen() sets it to true, and is idempotent")
    func markSeen() {
        let flow = GameFlow()
        flow.markTrainIntroSeen()
        #expect(flow.hasSeenTrainIntro == true)
        flow.markTrainIntroSeen()
        #expect(flow.hasSeenTrainIntro == true)
    }

    @Test("AC3: restart() keeps hasSeenTrainIntro true", arguments: GameStage.allCases)
    func restartKeepsSeen(stage: GameStage) {
        let flow = GameFlow(stage: stage)
        flow.markTrainIntroSeen()
        flow.restart()
        #expect(flow.hasSeenTrainIntro == true)
        #expect(flow.stage == .title)
    }

    @Test("restart() on an unseen flow keeps it unseen")
    func restartKeepsUnseen() {
        let flow = GameFlow(stage: .wrapUp)
        flow.restart()
        #expect(flow.hasSeenTrainIntro == false)
    }
}
