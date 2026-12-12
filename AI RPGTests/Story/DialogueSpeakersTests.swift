//
//  DialogueSpeakersTests.swift
//  AI RPGTests
//
//  Spec 013 · Gohan and Wally share the dialogue. Acceptance criterion 1.
//  Written blind from docs/specs/013-gohan-wally-dialogue.md.
//

import Testing
@testable import AI_RPG

@MainActor
@Suite("Spec 013 · Dialogue speakers and texts")
struct DialogueSpeakersTests {

    @Test("AC1: Teach speakers and texts")
    func teach() {
        #expect(TeachView.introSpeakers == [.wally, .gohan, .gohan])
        #expect(TeachView.askSpeaker == .gohan)
        #expect(TeachView.readySpeaker == .wally)
        #expect(TeachView.introLines == [
            "Beep! I'm ready to learn. Which tomatoes are good?",
            "Look at each tomato: how red it is, how big it is, and whether it has holes.",
            "Good tomatoes are red, big and have no holes. Drop each tomato in a basket!",
        ])
    }

    @Test("AC1: Train speakers")
    func train() {
        #expect(TrainView.startSpeaker == .gohan)
        #expect(TrainView.runningSpeaker == .wally)
        #expect(TrainView.agreeSpeaker == .wally)
    }

    @Test("AC1: Test speakers")
    func test() {
        #expect(TestView.startSpeaker == .wally)
        #expect(TestView.perfectSpeaker == .wally)
        #expect(TestView.partialSpeaker == .wally)
        #expect(TestView.badDataSpeaker == .gohan)
    }

    @Test("AC1: Wrap-up speakers and texts")
    func wrapUp() {
        #expect(WrapUpView.speakers == [.gohan, .gohan, .gohan, .wally, .wally])
        #expect(WrapUpView.answerSpeaker == .wally)
        #expect(WrapUpView.lines == [
            "You trained a real neural network! Wally's brain has 21 numbers, and training nudged them until his guesses got good.",
            "Good, varied examples matter. A robot that never saw a tomato with holes gets fooled.",
            "Chatbots use the same idea, with billions of numbers, trained on tons of text to guess the next word.",
            "Your turn! I read a few sentences. Which word comes next? Good tomatoes are red and…",
            "The end. Thanks for teaching me!",
        ])
    }
}
