# 007 · Explain the Oops meter

Issue: #13 · Round 2, item 2 · Amends 004 (Train scene) · Builds on 006 (bubble at the bottom)
Visual reference: Design adds `design/screens/08-oops-*.png` and a section in `design/README.md`.

## Context
The player saw "OOPS" during training and did not understand what it was. The meter is
the network's loss, and the core lesson of the Train scene is *training makes the
mistake smaller*. A layperson must get that from the game itself.

**Product decisions**
- **Pip explains it in the bubble** the first time the Train scene opens in this app
  launch (a short "help" sequence the player steps through with a Next arrow, like the
  Teach intro).
- A **"?" button** next to the meter replays that explanation at any time.
- A short **caption** next to the meter is always visible: "Oops = how wrong Pip is".
- The help lines live in a small Core type, `TrainHelp`, built so that spec 008 can add
  a second topic (the brain diagram) without changing this contract.
- "Seen" is remembered for the app launch only (no saving to disk). Play again does not
  replay the intro; the "?" button does.
- While Pip is explaining, Train and Test are disabled, so the explanation is never
  mixed with training talk.

## User story
As a player who has never heard of "loss", I read Pip's short explanation, understand
that the Oops meter is the size of Pip's mistake and that training makes it shrink,
and I can ask again with "?".

## Contract

### Core (`AI RPG/Core/`, `nonisolated` + `Sendable`)

```swift
nonisolated enum HelpTopic: String, CaseIterable, Sendable {
    case oops          // spec 008 adds `brain`
}

nonisolated enum TrainHelp {
    /// Exact lines Pip says for a topic, in order.
    static func lines(for topic: HelpTopic) -> [String]
    /// Topics played, in order, the first time the Train scene opens. This spec: [.oops].
    static let introTopics: [HelpTopic]
    /// introTopics.flatMap { lines(for: $0) }
    static var introLines: [String] { get }
}
```

Exact lines for `.oops`:
1. `See the Oops meter? It shows how wrong my guesses are. Full means very wrong, empty means right!`
2. `Each time you press Train, I guess, check my mistakes and nudge my brain. The oops should shrink!`

### GameFlow additions (same type)

```swift
// in GameFlow:
/// false on a new GameFlow. Not reset by restart().
private(set) var hasSeenTrainIntro: Bool
func markTrainIntroSeen()
```
Launch argument **`-skipIntros`**: the app starts with `hasSeenTrainIntro == true`
(so UI tests of other features can skip the intro). It combines with `-startStage`.

### Screen behaviour (Train)
- Scene opens and `hasSeenTrainIntro == false` → the bubble shows `TrainHelp.introLines[0]`
  and a Next arrow `train.dialogueNext` inside the bubble. Each tap shows the next line.
  Tapping Next on the last line calls `markTrainIntroSeen()` and the bubble returns to
  the normal spec 004 line for the current state.
- Tapping `train.oopsHelp` shows `TrainHelp.lines(for: .oops)` the same way (Next arrow,
  back to the normal line after the last one). It does not change `hasSeenTrainIntro`.
- While a help sequence shows: `train.train`, `train.test` and `train.oopsHelp` are
  disabled; `train.dialogueNext` exists only while a help sequence shows.
- While a training round runs, `train.oopsHelp` is disabled.
- Spec 004's normal lines, buttons and rules are otherwise unchanged.

### Accessibility identifiers (new)

| Element | Identifier | Notes |
|---|---|---|
| Next arrow in the bubble | `train.dialogueNext` | button, label `Next`; only while help shows |
| "?" button by the meter | `train.oopsHelp` | button, label `What is the Oops meter?`, at least 44×44 pt |
| Caption by the meter | `train.oopsCaption` | static text, exactly `Oops = how wrong Pip is` |

## Acceptance criteria
1. `TrainHelp.lines(for: .oops)` equals the 2 exact lines above, in order.
2. `TrainHelp.introTopics.contains(.oops)` and `TrainHelp.introLines == TrainHelp.introTopics.flatMap { TrainHelp.lines(for: $0) }`.
3. `GameFlow().hasSeenTrainIntro == false`; after `markTrainIntroSeen()` it is true; `restart()` keeps it true.
4. Launching with `-startStage train` (no `-skipIntros`): `train.dialogue` shows `TrainHelp.introLines[0]`, `train.dialogueNext` exists, `train.train` and `train.test` are disabled.
5. Tapping `train.dialogueNext` steps through every line of `TrainHelp.introLines` in order; after the tap on the last line `train.dialogueNext` disappears, the dialogue is `Press Train and watch my brain learn!` and `train.train` is enabled.
6. Launching with `-startStage train -skipIntros`: no `train.dialogueNext`, dialogue `Press Train and watch my brain learn!`, `train.train` enabled (spec 004 criterion 10 holds).
7. `train.oopsCaption` exists with text `Oops = how wrong Pip is`, next to `train.oops` (frames vertically overlap or the caption is directly above/below the meter).
8. `train.oopsHelp` exists with label `What is the Oops meter?` and a frame at least 44×44 pt.
9. After the intro (or with `-skipIntros`), tapping `train.oopsHelp` shows the `.oops` lines in order with `train.dialogueNext`; after the last one the dialogue returns to the normal line (`Press Train and watch my brain learn!` before any round, `I agree with all your examples now!` after a round that made Pip agree with all).
10. While a help sequence shows, `train.train`, `train.test` and `train.oopsHelp` are disabled.
11. While a training round runs (right after tapping `train.train`), `train.oopsHelp` is disabled; it is enabled again when the round ends.
12. Play again (`wrap.playAgain`) then reaching Train again does not show the intro (no `train.dialogueNext` on arrival).
13. All spec 004 and 006 criteria still hold (existing tests may add `-skipIntros`).
14. The "?" button and caption match Design's reference, read as part of the meter, and fit on the team's iPhones without scrolling (visual review).

## Out of scope
Explaining the brain diagram (008), saving "seen" across launches, explaining the
chart separately, changing the loss formula or `oopsPercent`.
