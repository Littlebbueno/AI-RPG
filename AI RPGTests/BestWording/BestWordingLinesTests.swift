//
//  BestWordingLinesTests.swift
//  AI RPGTests
//
//  Spec 014 (round 5) · best / not best wording. AC2, AC9 (text part).
//  Written blind from docs/specs/014-best-apples-wording.md.
//

import Testing
import Foundation
@testable import AI_RPG

@MainActor
@Suite("Spec 014 · Best wording")
struct BestWordingLinesTests {

    @Test("AC2: the ask line")
    func askLine() {
        #expect(TeachView.askLine == "Best apple, or not?")
    }

    @Test("AC9: bad-data line and wrap-up line 4")
    func testAndWrapLines() {
        #expect(TestView.badDataLine == "This Pip only ever saw red apples. Now it thinks any clean apple is best!")
        #expect(WrapUpView.lines[3] == "Your turn! I read a few sentences. Which word comes next? Best apples are red and…")
    }

    @Test("AC2/AC10: no teach, train-help or test line contains ripe, size words or 'not yet' (except Pip's 'knows nothing yet')")
    func noOldWords() {
        var lines = TeachView.introLines + [TeachView.askLine, TestView.badDataLine] + WrapUpView.lines
        lines += TrainHelp.lines(for: .brain) + TrainHelp.lines(for: .oops)
        for line in lines {
            #expect(!line.localizedCaseInsensitiveContains("ripe"), "ripe in: \(line)")
            #expect(!line.contains("not yet") && !line.contains("Not yet"), "not yet in: \(line)")
        }
        for line in TeachView.introLines + [TeachView.askLine] {
            #expect(!line.contains(" big"), "size word in: \(line)")
            #expect(!line.localizedCaseInsensitiveContains("size"), "size in: \(line)")
        }
    }
}
