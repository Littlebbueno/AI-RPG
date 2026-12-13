# 019 · How Pip learns: four steps, with a visual

Issue: see "Explain the training algorithm with a visual" · Round 7, item (a) · Builds on 008, 012, 018
Design picks the visual (owner waived approval): reference in `design/` before Dev starts.

## Context
Owner: explain the training algorithm better, short and kid-friendly, with something visual. Idea: **guess → check → nudge → repeat**, on the real 2-4-1 brain (inputs redness and damage, output "best?"). Reuse the existing help/bubble flow and the `?` next to the brain; no new buttons, screens or characters. The explanation plays in focus mode (018).

## Contract

```swift
extension HelpTopic { case learning }       // after .brain, .oops in the enum (CaseIterable order: brain, oops, learning)

enum LearningStage: String, CaseIterable { case guess, check, nudge, repeatStage = "repeat" }
extension TrainHelp {
    static func lines(for: .learning) -> [String]      // 5 lines below
    static func learningStage(line index: Int) -> LearningStage?   // [nil, .guess, .check, .nudge, .repeatStage]; out of range nil
}
```

`TrainHelp.lines(for: .learning)`:
1. `Here is how I learn, in four steps. Watch my brain!`
2. `One, I guess. The two numbers of an apple flow along my lines to my answer.`
3. `Two, I check. I compare my answer with yours. The gap between them is my oops.`
4. `Three, I nudge. Lines that pushed the wrong way get a little weaker, the others a little stronger.`
5. `Four, I repeat. Again and again, on all your apples, until the oops is small!`

Order: `introTopics = [.brain, .learning, .oops]` (intro lines 6 + 5 + 2 = 13; `lineStarts == [0, 6, 11]`). `train.brainHelp` replays `[.brain, .learning]` (11 lines, `lineStarts == [0, 6]`); `train.oopsHelp` replays `[.oops]`. `focus(for: .learning, line:)` returns `nil` for line 0 and `.connections` for lines 1 to 4 (the glow of spec 008 stays on the lines). Pip poses happy on the first line of each topic.

**Visual** (Design's reference; contract only fixes this): on lines 1 to 4 the brain diagram shows an animation of the stage, driven by `learningStage(line:)`:
- `guess`: a signal flows forward, inputs → hidden → output.
- `check`: the output dot is shown next to the right answer (the teacher's label), with the gap marked.
- `nudge`: some connections visibly get thicker and others thinner.
- `repeat`: the loop (a small cycle mark or the four steps lighting in turn).
The animation uses the real network's current numbers where it can (no random fake values), loops while the line is on screen, and is static (a final frame) with Reduce Motion. A small step marker shows the four stages with the active one highlighted.

Identifiers: `train.learningStage`: an element (visible only in `.learning` lines 1 to 4, hidden in line 0) whose `accessibilityValue` is the stage raw value (`guess`, `check`, `nudge`, `repeat`) and whose label is `Learning step`. The step marker items are `train.learningStep.guess|check|nudge|repeat`, the active one has value `active`, the others `inactive`.

No change to the network, `TrainingSession` or numbers.

## Acceptance criteria
1. `TrainHelp.lines(for: .learning)` equals the 5 lines; `HelpTopic.allCases == [.brain, .oops, .learning]`.
2. `learningStage(line:)` is `[nil, .guess, .check, .nudge, .repeatStage]` for 0...4 and nil for 5 and -1; `focus(for: .learning, line:)` is `[nil, .connections ×4]`.
3. `introTopics == [.brain, .learning, .oops]`; `introLines.count == 13`; `lineStarts(for: introTopics) == [0, 6, 11]`; `lineStarts(for: [.brain, .learning]) == [0, 6]`.
4. UI, `-startStage train` (no `-skipIntros`): the bubble reads the 6 brain lines, then the 5 learning lines, then the 2 Oops lines, in order; learning lines run in focus mode (018 criteria 3 and 4); the Oops lines run on the normal screen.
5. UI, learning lines 1 to 4: `train.learningStage` exists with value `guess`, `check`, `nudge`, `repeat` in that order, and `train.learningStep.<stage>` is `active` only for the current stage; on line 0 and on the Oops lines neither exists.
6. UI, `-skipIntros`: tapping `train.brainHelp` plays the 6 brain + 5 learning lines (11); tapping `train.oopsHelp` plays only the 2 Oops lines.
7. UI, Reduce Motion on (`-UIAccessibilityReduceMotionEnabled YES` if the launch flag exists, or Design's own flag): learning screens still show stage value and markers; no crash; the intro can be completed.
8. UI, iPhone SE and iPad, AX5 and AX3: every learning line fits (bubble scrolls), `train.learningStage`, the markers and `train.dialogueNext` are inside the screen and do not intersect (spec 016 rules).
9. The game flow reaches Test as before after the intro (existing flow tests keep passing). QA updates old tests that counted 8 intro lines or `lineStarts == [0, 6]`.
10. Visual review by Design: the four stages are clearly different, readable on the smallest iPhone, and done in the pixel style.

## Out of scope
New buttons, screens, characters, story; a real maths lesson (no formulas); changing training.
