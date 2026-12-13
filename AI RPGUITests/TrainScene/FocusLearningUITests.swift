//
//  FocusLearningUITests.swift
//  AI RPGUITests
//
//  Spec 018 (focus mode) AC3–8 and spec 019 (how Pip learns) AC4–8.
//  Written blind from docs/specs/018-focus-mode-brain-help.md and 019-how-pip-learns-visual.md.
//  019 AC10 (visual review) is Design's. The same tests run on iPhone SE and iPad (AC8).
//

import XCTest

final class FocusLearningUITests: XCTestCase {

    private var app: XCUIApplication!
    private let ax5 = "UICTContentSizeCategoryAccessibilityXXXL"
    private let ax3 = "UICTContentSizeCategoryAccessibilityL"

    private let brainLines = [
        "This is my brain! Each dot is a neuron, a tiny part that holds a number.",
        "Left dots: the two numbers I see in an apple, how red and how damaged.",
        "Middle dots: my thinking. The brighter a dot, the bigger its number.",
        "Right dot: my answer, how sure I am it is a best apple. Bright means best!",
        "Lines are connections. Solid pushes to best, dashed to not best. Thicker is stronger.",
        "Training changes the lines a little at each step, until I pick the same best apples as you.",
    ]
    private let learningLines = [
        "Here is how I learn, in four steps. Watch my brain!",
        "One, I guess. The two numbers of an apple flow along my lines to my answer.",
        "Two, I check. I compare my answer with yours. The gap between them is my oops.",
        "Three, I nudge. Lines that pushed the wrong way get a little weaker, the others a little stronger.",
        "Four, I repeat. Again and again, on all your apples, until the oops is small!",
    ]
    private let oopsLines = [
        "See the Oops meter? It shows how wrong my guesses are. Full means very wrong, empty means right!",
        "Each Train nudges my lines toward your answers. The oops shrinks; check marks show we agree.",
    ]
    private let startLine = "Press Train and watch my brain learn!"
    private let stages = ["guess", "check", "nudge", "repeat"]

    private let hiddenInFocus = ["train.oops", "train.oopsCaption", "train.oopsHelp", "train.brainHelp",
                                 "train.steps", "train.train", "train.test"]
    private let keptInFocus = ["train.brain", "train.brainInput.red", "train.brainInput.damage",
                               "train.brainOutput", "train.brainLegend", "train.dialogue", "train.dialogueNext"]
    private let restored = ["train.oops", "train.oopsCaption", "train.oopsHelp", "train.brainHelp",
                            "train.steps", "train.train", "train.test", "train.example.0"]

    private enum Kind { case brain(Int), learning(Int), oops(Int)
        var isFocus: Bool { if case .oops = self { return false } else { return true } }
    }

    override func setUpWithError() throws {
        continueAfterFailure = true
        app = XCUIApplication()
        XCUIDevice.shared.orientation = .portrait
    }

    // MARK: Helpers

    @MainActor
    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    @MainActor
    private func button(_ id: String) -> XCUIElement { app.buttons.matching(identifier: id).firstMatch }

    @MainActor
    private func waitFor(_ e: XCUIElement, _ format: String, _ args: Any..., timeout: TimeInterval = 5) -> Bool {
        let p = NSPredicate(format: format, argumentArray: args)
        return XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: p, object: e)], timeout: timeout) == .completed
    }

    @MainActor
    private var screen: CGRect { app.windows.firstMatch.frame }

    @MainActor
    private func launch(skipIntros: Bool, size: String? = nil, reduceMotion: Bool = false) {
        var args = ["-startStage", "train"]
        if skipIntros { args.append("-skipIntros") }
        if let size { args += ["-UIPreferredContentSizeCategoryName", size] }
        if reduceMotion { args += ["-UIAccessibilityReduceMotionEnabled", "YES"] }
        app.launchArguments = args
        app.launch()
        XCTAssertTrue(element("train.screen").waitForExistence(timeout: 10), "train.screen not shown")
    }

    private func lineKinds(_ topics: [String]) -> [(String, Kind)] {
        var out: [(String, Kind)] = []
        for t in topics {
            switch t {
            case "brain": out += brainLines.enumerated().map { ($0.element, Kind.brain($0.offset)) }
            case "learning": out += learningLines.enumerated().map { ($0.element, Kind.learning($0.offset)) }
            default: out += oopsLines.enumerated().map { ($0.element, Kind.oops($0.offset)) }
            }
        }
        return out
    }

    /// Status-bar height, used as the top safe area. Falls back to common device values.
    @MainActor
    private var safeTop: CGFloat {
        let sb = app.statusBars.firstMatch
        if sb.exists, sb.frame.maxY > 0 { return sb.frame.maxY }
        return screen.width <= 375 ? 20 : (screen.width > 500 ? 24 : 59)
    }

    /// Waits until the frame stops changing (fade or growth finished).
    @MainActor
    private func settledFrame(_ id: String) -> CGRect {
        let e = element(id)
        var last = e.frame
        for _ in 0..<15 {
            Thread.sleep(forTimeInterval: 0.2)
            let now = e.frame
            if abs(now.minX - last.minX) < 0.5, abs(now.minY - last.minY) < 0.5,
               abs(now.width - last.width) < 0.5, abs(now.height - last.height) < 0.5 { return now }
            last = now
        }
        return last
    }

    // MARK: Per-line checks

    @MainActor
    private func checkHidden(_ ctx: String) {
        for id in hiddenInFocus {
            XCTAssertTrue(waitFor(element(id), "exists == false", timeout: 3), "\(id) still shown in focus mode (\(ctx))")
        }
        for i in 0..<8 {
            XCTAssertFalse(element("train.example.\(i)").exists, "train.example.\(i) still shown in focus mode (\(ctx))")
        }
    }

    @MainActor
    private func checkKept(_ ctx: String) {
        for id in keptInFocus {
            XCTAssertTrue(element(id).waitForExistence(timeout: 3), "\(id) missing in focus mode (\(ctx))")
        }
        XCTAssertTrue(button("train.dialogueNext").isHittable, "train.dialogueNext not tappable (\(ctx))")
    }

    @MainActor
    private func checkNormal(_ ctx: String) {
        for id in hiddenInFocus + ["train.example.0"] {
            XCTAssertTrue(element(id).waitForExistence(timeout: 3), "\(id) missing on an Oops line (\(ctx))")
        }
        XCTAssertTrue(button("train.dialogueNext").isHittable, "train.dialogueNext not tappable (\(ctx))")
    }

    @MainActor
    private func checkCentred(_ ctx: String) {
        let brain = settledFrame("train.brain")
        let dialogue = element("train.dialogue").frame
        let top = safeTop
        let midY = (top + dialogue.minY) / 2
        XCTAssertLessThanOrEqual(abs(brain.midX - screen.midX), 8,
                                 "brain not centred horizontally (\(ctx)): \(brain) screen \(screen)")
        XCTAssertLessThanOrEqual(abs(brain.midY - midY), 24,
                                 "brain not centred vertically (\(ctx)): \(brain), free area \(top)…\(dialogue.minY)")
    }

    @MainActor
    private func checkStage(_ kind: Kind, _ ctx: String) {
        let stage = element("train.learningStage")
        if case .learning(let i) = kind, i >= 1 {
            let name = stages[i - 1]
            XCTAssertTrue(stage.waitForExistence(timeout: 3), "train.learningStage missing (\(ctx))")
            XCTAssertTrue(waitFor(stage, "value == %@", name), "train.learningStage value \(String(describing: stage.value)), expected \(name) (\(ctx))")
            XCTAssertEqual(stage.label, "Learning step", "train.learningStage label (\(ctx))")
            for s in stages {
                let m = element("train.learningStep.\(s)")
                XCTAssertTrue(m.waitForExistence(timeout: 3), "train.learningStep.\(s) missing (\(ctx))")
                XCTAssertEqual(m.value as? String, s == name ? "active" : "inactive", "train.learningStep.\(s) (\(ctx))")
            }
        } else {
            XCTAssertTrue(waitFor(stage, "exists == false", timeout: 3), "train.learningStage shown (\(ctx))")
            for s in stages {
                XCTAssertFalse(element("train.learningStep.\(s)").exists, "train.learningStep.\(s) shown (\(ctx))")
            }
        }
    }

    /// Walks the given lines. Returns when Next is gone. `centred`: check spec 018 AC4 on focus lines.
    @MainActor
    private func walk(_ lines: [(String, Kind)], _ where_: String, centred: Bool, fit: Bool = false) {
        let next = button("train.dialogueNext")
        let dialogue = element("train.dialogue")
        XCTAssertTrue(next.waitForExistence(timeout: 5), "train.dialogueNext missing (\(where_))")
        for (n, (text, kind)) in lines.enumerated() {
            let ctx = "\(where_), line \(n + 1)"
            guard waitFor(dialogue, "label == %@", text) else {
                XCTFail("expected '\(text)' but dialogue reads '\(dialogue.label)' (\(ctx))")
                return
            }
            if kind.isFocus {
                checkHidden(ctx)
                checkKept(ctx)
                if centred { checkCentred(ctx) }
            } else {
                checkNormal(ctx)
            }
            checkStage(kind, ctx)
            if fit && kind.isFocus { checkFit(kind, ctx) }
            if next.exists { next.tap() }
        }
        XCTAssertTrue(waitFor(next, "exists == false"), "train.dialogueNext still shown after the help (\(where_))")
    }

    /// Spec 018 AC8 / 019 AC8: inside the screen, no overlaps (spec 016 rules).
    @MainActor
    private func checkFit(_ kind: Kind, _ ctx: String) {
        var ids = ["train.brain", "train.dialogue", "train.dialogueNext"]
        var markers: [String] = []
        if case .learning(let i) = kind, i >= 1 {
            ids.append("train.learningStage")
            markers = stages.map { "train.learningStep.\($0)" }
            ids += markers
        }
        var frames: [String: CGRect] = [:]
        for id in ids {
            let f = element(id).frame
            frames[id] = f
            XCTAssertGreaterThanOrEqual(f.minX, -0.5, "\(id) left of the screen (\(ctx)): \(f)")
            XCTAssertGreaterThanOrEqual(f.minY, -0.5, "\(id) above the screen (\(ctx)): \(f)")
            XCTAssertLessThanOrEqual(f.maxX, screen.width + 0.5, "\(id) right of the screen (\(ctx)): \(f)")
            XCTAssertLessThanOrEqual(f.maxY, screen.height + 0.5, "\(id) below the screen (\(ctx)): \(f)")
        }
        func overlaps(_ a: String, _ b: String) {
            guard let fa = frames[a], let fb = frames[b] else { return }
            let r = fa.intersection(fb)
            XCTAssertFalse(!r.isNull && r.width > 1 && r.height > 1, "\(a) \(fa) overlaps \(b) \(fb) (\(ctx))")
        }
        overlaps("train.brain", "train.dialogue")
        overlaps("train.brain", "train.dialogueNext")
        for m in markers + ["train.learningStage"] where frames[m] != nil {
            overlaps(m, "train.dialogue")
            overlaps(m, "train.dialogueNext")
        }
        for i in markers.indices { for j in markers.indices where j > i { overlaps(markers[i], markers[j]) } }
    }

    // MARK: 018 AC3–6, 019 AC4–5: the intro

    @MainActor
    func testIntroRunsBrainLearningOopsWithFocusMode() {
        launch(skipIntros: false)
        walk(lineKinds(["brain", "learning", "oops"]), "intro", centred: true)
        XCTAssertTrue(waitFor(element("train.dialogue"), "label == %@", startLine), "after the intro: \(element("train.dialogue").label)")
        for id in restored { XCTAssertTrue(element(id).waitForExistence(timeout: 3), "\(id) not back after the intro") }
        XCTAssertTrue(waitFor(button("train.train"), "enabled == true"), "train.train not enabled after the intro")
        XCTAssertFalse(button("train.test").isEnabled, "train.test enabled before any training")
        XCTAssertTrue(button("train.brainHelp").isEnabled)
        XCTAssertTrue(button("train.oopsHelp").isEnabled)
        XCTAssertEqual(element("train.steps").label, "Steps: 0")
    }

    // MARK: 018 AC6–7, 019 AC6: the ? buttons

    @MainActor
    func testBrainHelpReplaysBrainAndLearningInFocusMode() {
        launch(skipIntros: true)
        XCTAssertTrue(waitFor(element("train.dialogue"), "label == %@", startLine))
        let before = ["train.train", "train.test", "train.oopsHelp", "train.brainHelp"].map { button($0).isEnabled }
        button("train.brainHelp").tap()
        walk(lineKinds(["brain", "learning"]), "brain ?", centred: true)
        XCTAssertTrue(waitFor(element("train.dialogue"), "label == %@", startLine), "after brain help: \(element("train.dialogue").label)")
        for id in restored { XCTAssertTrue(element(id).waitForExistence(timeout: 3), "\(id) not back after brain ?") }
        let after = ["train.train", "train.test", "train.oopsHelp", "train.brainHelp"].map { button($0).isEnabled }
        XCTAssertEqual(after, before, "enabled states changed by the brain help (train, test, oopsHelp, brainHelp)")
        XCTAssertEqual(element("train.steps").label, "Steps: 0")
    }

    @MainActor
    func testOopsHelpReplaysOnlyOopsLinesOnTheNormalScreen() {
        launch(skipIntros: true)
        XCTAssertTrue(waitFor(element("train.dialogue"), "label == %@", startLine))
        button("train.oopsHelp").tap()
        walk(lineKinds(["oops"]), "oops ?", centred: false)
        XCTAssertTrue(waitFor(element("train.dialogue"), "label == %@", startLine), "after oops help: \(element("train.dialogue").label)")
        for id in restored { XCTAssertTrue(element(id).exists, "\(id) missing after oops ?") }
    }

    @MainActor
    func testBrainHelpAfterARoundRestoresTheScreen() {
        launch(skipIntros: true)
        let train = button("train.train")
        XCTAssertTrue(waitFor(train, "enabled == true"))
        train.tap()
        XCTAssertTrue(waitFor(element("train.steps"), "label == %@", "Steps: 300", timeout: 15), "round did not finish")
        XCTAssertTrue(waitFor(button("train.test"), "enabled == true"))
        XCTAssertTrue(waitFor(button("train.brainHelp"), "enabled == true"))
        button("train.brainHelp").tap()
        walk(lineKinds(["brain", "learning"]), "brain ? after a round", centred: false)
        for id in restored { XCTAssertTrue(element(id).waitForExistence(timeout: 3), "\(id) not back after brain ? (round)") }
        XCTAssertEqual(element("train.steps").label, "Steps: 300", "help changed the steps")
        XCTAssertTrue(button("train.test").isEnabled, "train.test not enabled after the help")
        XCTAssertTrue(button("train.train").isEnabled, "train.train not enabled after the help")
    }

    // MARK: 019 AC7: Reduce Motion

    @MainActor
    func testReduceMotionStillShowsStagesAndCompletes() {
        launch(skipIntros: false, reduceMotion: true)
        walk(lineKinds(["brain", "learning", "oops"]), "intro with Reduce Motion", centred: false)
        XCTAssertTrue(waitFor(element("train.dialogue"), "label == %@", startLine), "after the intro: \(element("train.dialogue").label)")
        XCTAssertTrue(waitFor(button("train.train"), "enabled == true"), "train.train not enabled after the intro")
        XCTAssertTrue(app.state == .runningForeground, "app is not running")
    }

    // MARK: 018 AC8, 019 AC8: large text (run on iPhone SE and iPad)

    @MainActor
    private func fitAt(_ size: String) {
        launch(skipIntros: false, size: size)
        walk(lineKinds(["brain", "learning", "oops"]), "intro at large text", centred: false, fit: true)
        XCTAssertTrue(waitFor(button("train.train"), "enabled == true"), "train.train not enabled after the intro")
    }

    @MainActor func testFocusAndLearningFitAtAX5() { fitAt(ax5) }
    @MainActor func testFocusAndLearningFitAtAX3() { fitAt(ax3) }
}
