//
//  StoryTests.swift
//  AI RPGTests
//
//  Spec 012 · Gohan and the opening story. Acceptance criteria 1 and 2.
//  Written blind from docs/specs/012-gohan-opening-story.md.
//

import Testing
@testable import AI_RPG

@Suite("Spec 012 · Story")
struct StoryTests {

    private let expected: [(Speaker, StoryScene, String)] = [
        (.gohan, .sunset, "So many tomatoes this year… and my old back is so slow."),
        (.gohan, .sunset, "Sorting good tomatoes from bad ones takes me all day."),
        (.gohan, .night, "I have an idea! A little robot could sort them for me."),
        (.gohan, .night, "A few screws, a tiny brain… and there!"),
        (.wally, .morning, "Beep! Hello? My brain is brand new. I know nothing yet."),
        (.gohan, .morning, "Good morning, Wally! Let's pick good tomatoes to teach you."),
        (.gohan, .morning, "Will you help me choose? Wally learns from examples."),
    ]

    @Test("AC1: the opening has the 7 exact lines in order")
    func openingLines() {
        #expect(Story.opening.count == 7)
        for (i, line) in Story.opening.enumerated() where i < expected.count {
            #expect(line.speaker == expected[i].0, "line \(i + 1) speaker")
            #expect(line.scene == expected[i].1, "line \(i + 1) scene")
            #expect(line.text == expected[i].2, "line \(i + 1) text")
        }
    }

    @Test("AC1: speaker and scene counts")
    func counts() {
        #expect(Story.opening.filter { $0.speaker == .gohan }.count == 6)
        #expect(Story.opening.filter { $0.speaker == .wally }.count == 1)
        #expect(Story.opening[4].speaker == .wally)
        #expect(Story.opening.filter { $0.scene == .sunset }.count == 2)
        #expect(Story.opening.filter { $0.scene == .night }.count == 2)
        #expect(Story.opening.filter { $0.scene == .morning }.count == 3)
    }

    @Test("AC2: speaker display names")
    func displayNames() {
        #expect(Speaker.gohan.displayName == "GOHAN")
        #expect(Speaker.wally.displayName == "WALLY")
    }

    @Test("Scene raw values are the words used as accessibility values")
    func sceneRawValues() {
        #expect(StoryScene.allCases == [.sunset, .night, .morning])
        #expect(StoryScene.sunset.rawValue == "sunset")
        #expect(StoryScene.night.rawValue == "night")
        #expect(StoryScene.morning.rawValue == "morning")
        #expect(Speaker.gohan.rawValue == "gohan")
        #expect(Speaker.wally.rawValue == "wally")
    }

    @Test("StoryLine is Equatable")
    func equatable() {
        let a = StoryLine(speaker: .gohan, scene: .sunset, text: "x")
        #expect(a == StoryLine(speaker: .gohan, scene: .sunset, text: "x"))
        #expect(a != StoryLine(speaker: .wally, scene: .sunset, text: "x"))
    }
}
