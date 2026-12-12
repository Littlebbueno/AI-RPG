//
//  WallyRenameUITests.swift
//  AI RPGUITests
//
//  Spec 010 · Rename Pip → Wally and apples → tomatoes. Acceptance criteria 8 and 9.
//  Written blind from docs/specs/010-wally-and-tomatoes.md. The exact texts of the
//  "Text rule" are asserted in the renamed scene tests (Teach, Train, Test, Title, Wrap-up).
//  This suite checks the identifiers and that no old name is left in any scene.
//  Checked per scene: identifier and label of every element (hints and values are not
//  reachable through a query predicate).
//

import XCTest

final class WallyRenameUITests: XCTestCase {

    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        XCUIDevice.shared.orientation = .portrait
    }

    @MainActor
    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    @MainActor
    private func launch(stage: String?, screen: String) {
        app.launchArguments = (stage.map { ["-startStage", $0] } ?? []) + ["-skipIntros"]
        app.launch()
        XCTAssertTrue(element(screen).waitForExistence(timeout: 10), "\(screen) not shown")
    }

    /// No element in the scene whose identifier or label contains the word pip / apple (any case).
    @MainActor
    private func assertNoOldNames(_ scene: String) {
        let old = #"(?i).*\b(pip|pip's|apples?)\b.*"#
        let byIdentifier = app.descendants(matching: .any).matching(NSPredicate(format: "identifier MATCHES %@", old))
        let byLabel = app.descendants(matching: .any).matching(NSPredicate(format: "label MATCHES %@", old))
        let ids = byIdentifier.allElementsBoundByIndex.map { "id=\($0.identifier)" }
        let labels = byLabel.allElementsBoundByIndex.map { "label=\($0.label)" }
        XCTAssertTrue(ids.isEmpty && labels.isEmpty, "\(scene): old names left: \(ids + labels)")
    }

    /// Title always shows Wally. In dialogue scenes (spec 013) the portrait shows whoever speaks: Wally or Gohan.
    @MainActor
    private func assertWally(_ scene: String) {
        let wally = element("\(scene).wally")
        let gohan = element("\(scene).gohan")
        if scene == "title" {
            XCTAssertTrue(wally.waitForExistence(timeout: 5), "\(scene).wally missing")
        } else {
            XCTAssertTrue(wally.waitForExistence(timeout: 5) || gohan.exists, "\(scene): no speaker portrait (wally or gohan)")
        }
        if wally.exists { XCTAssertEqual(wally.label, "Wally, a tiny robot", "\(scene).wally label") }
        XCTAssertFalse(element("\(scene).pip").exists, "\(scene).pip still exists")
    }

    @MainActor
    func testTitleSceneUsesWally() {
        launch(stage: nil, screen: "title.screen")
        assertWally("title")
        assertNoOldNames("title")
    }

    @MainActor
    func testTeachSceneUsesWallyAndTomato() {
        launch(stage: "teach", screen: "teach.screen")
        assertWally("teach")
        XCTAssertTrue(element("teach.tomato").waitForExistence(timeout: 5), "teach.tomato missing")
        XCTAssertFalse(element("teach.apple").exists, "teach.apple still exists")
        assertNoOldNames("teach")
    }

    @MainActor
    func testTrainSceneUsesWally() {
        launch(stage: "train", screen: "train.screen")
        assertWally("train")
        assertNoOldNames("train")
    }

    @MainActor
    func testTestSceneUsesWally() {
        launch(stage: "test", screen: "test.screen")
        assertWally("test")
        assertNoOldNames("test")
    }

    @MainActor
    func testWrapUpSceneUsesWally() {
        launch(stage: "wrapUp", screen: "wrap.screen")
        assertWally("wrap")
        assertNoOldNames("wrap")
    }

    // MARK: Spec 011 AC14: Ripe / Not yet are gone from every visible string

    /// Labels only; identifiers such as teach.ripe / teach.notYet stay.
    @MainActor
    private func assertNoRipeWords(_ scene: String) {
        let old = #"(?i).*\b(ripe|not yet)\b.*"#
        let byLabel = app.descendants(matching: .any).matching(NSPredicate(format: "label MATCHES %@", old))
        let labels = byLabel.allElementsBoundByIndex.map { "label=\($0.label)" }
        XCTAssertTrue(labels.isEmpty, "\(scene): old Ripe / Not yet words left: \(labels)")
    }

    @MainActor
    func testNoRipeWordsInAnyScene() {
        for (stage, screen) in [("teach", "teach.screen"), ("train", "train.screen"),
                                ("test", "test.screen"), ("wrapUp", "wrap.screen")] {
            app.terminate()
            launch(stage: stage, screen: screen)
            assertNoRipeWords(stage)
        }
        app.terminate()
        launch(stage: nil, screen: "title.screen")
        assertNoRipeWords("title")
    }
}
