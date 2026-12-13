# 018 · Focus mode while Pip explains the brain

Issue: see "Focus mode while Pip explains the brain" · Round 7, item (b) · Amends 004, 007, 008, 016 (Train)
Used by 019 (the learning explanation plays in this mode).

## Context
Owner: while the brain drawing and the training algorithm are explained, hide everything else and centre the drawing, so the player focuses. The Oops help keeps today's behaviour (the Oops panel is the thing explained there). No new screens, buttons or characters; the existing bubble flow stays.

## Contract

```swift
extension HelpTopic { case learning }          // added by spec 019; this spec only needs the property below
extension TrainHelp {
    /// true while this topic is explained with everything else hidden: .brain and .learning; false for .oops
    static func isFocusMode(for topic: HelpTopic) -> Bool
}
```

While a help line of a topic with `isFocusMode == true` is on screen in Train (intro or a `?` replay):
- **Hidden** (not present in the accessibility tree, `exists == false`): `train.oops`, `train.oopsCaption`, `train.oopsHelp`, `train.brainHelp`, `train.steps`, `train.train`, `train.test`, every `train.example.<i>` card and the Oops chart.
- **Kept**: the brain diagram (`train.brainInput.red`, `train.brainInput.damage`, `train.brainOutput`, `train.brainLegend`) and Pip with the bubble (`train.dialogue`, `train.dialogueNext`).
- The brain diagram is **centred**: horizontally in the screen, and vertically in the free area between the top safe area and the top of `train.dialogue`.
- It may grow to use the freed space (Design decides the size; at least as large as in the normal layout).
- Moving in or out of focus mode is one short fade (about 0.25 s; Design may set it). With Reduce Motion it is instant.
- When the explanation ends (last line tapped, or the sequence closes), every hidden element returns exactly as before (same ids, enabled states, values), and the intro still ends on the normal Train screen.

Text amendment (lines that mention tapping an apple, now hidden): `TrainHelp.lines(for: .brain)` line 2 becomes
`Left dots: the two numbers I see in an apple, how red and how damaged.` (other brain lines unchanged).

Highlights, `focus(for:line:)`, `lineStarts`, ids and the Oops help are unchanged. Oops help (`.oops`) shows the normal screen as today (brain dims, panel glows).

## Acceptance criteria
1. `isFocusMode(for: .brain) == true`, `isFocusMode(for: .oops) == false` (and `.learning == true` once 019 exists).
2. `TrainHelp.lines(for: .brain)[1]` equals the amended text; the other five brain lines are unchanged.
3. UI, `-startStage train` (no `-skipIntros`), on every brain line: the hidden elements above do not exist; the kept ones exist; `train.dialogueNext` is tappable.
4. UI, same, the frame of `train.brainInput.red` ∪ `train.brainOutput` ∪ the hidden-free brain area is centred: the horizontal centre of the diagram is within 8 pt of the screen centre; its vertical centre is within 24 pt of the middle of [top safe area, `train.dialogue` top]. (The diagram's frame is the union of the brain input, output and the hidden neurons frames; Design may expose `train.brain` as one element, then use it.)
5. UI, on the Oops lines of the intro: `train.oops`, `train.train`, `train.test` and the example cards exist, as today.
6. UI, after the last intro line (and after a `train.brainHelp` replay with `-skipIntros`): all of `train.oops`, `train.oopsCaption`, `train.oopsHelp`, `train.brainHelp`, `train.steps`, `train.train`, `train.test`, `train.example.0` exist again, with the same enabled states as before the help.
7. UI, `-skipIntros`, tap `train.brainHelp`: focus mode as in 3; `train.oopsHelp` replay: no focus mode.
8. UI, iPhone SE and iPad, AX5 and AX3: in focus mode the brain diagram, `train.dialogue` and `train.dialogueNext` are inside the screen and do not intersect (spec 016 rules).
9. Specs 004, 007, 008, 010 to 016 otherwise unchanged. QA updates tests that read line 2 or expected the example cards during the brain tour.

## Out of scope
New buttons, screens, lines beyond 019, changing the network or numbers.
