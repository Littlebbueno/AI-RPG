# 013 · Gohan and Wally share the dialogue

Issue: #23 · Round 3, item 4 · Builds on 010, 011 and 012 · Amends 003, 004, 005, 006, 007
Visual reference: Design's README sections "Round 3" and "Spec 012" (name tab, portraits).
Design adds `design/screens/13-dialogue-*.png` (one per scene and speaker).

## Context
In Teach, Train, Test and Wrap-up the bubble now has **two speakers**, as in the story (012).
**Gohan** guides, explains and tells the player what to do. **Wally** speaks as the
learner: his feelings, what he sees, his guesses. Same bar as 006: the speaker's
portrait on the left, the same bubble and arrow, plus the speaker's name (`GOHAN` indigo, `WALLY` teal). In these four scenes Design
shows it as a **name plate on the portrait** (not the edge tab of 012, which only the
story keeps), so the 24 pt gap above the bar and the bubble stay exactly as in 006. Wally's own face (idle, happy…) still reacts as before when he speaks.

## Contract

`Speaker` comes from 012. Each scene exposes who says each line (parallel to its lines;
the text lines keep their current names and types).

```swift
// DialogueBar gets the speaker (Gohan's mood comes from Design's README mapping)
struct DialogueBar<Accessory: View>: View {
    let speaker: Speaker
    // …everything else as in 006; the portrait is Gohan's or Wally's face
}

// TeachView
static let introSpeakers: [Speaker]   // [.wally, .gohan, .gohan]
static let askSpeaker: Speaker        // .gohan
static let readySpeaker: Speaker      // .wally
// TrainView
static let startSpeaker: Speaker      // .gohan
static let runningSpeaker: Speaker    // .wally
static let agreeSpeaker: Speaker      // .wally
// TrainHelp: every help line (.brain tour and .oops) is spoken by Wally (first person)
// TestView
static let startSpeaker: Speaker      // .wally
static let perfectSpeaker: Speaker    // .wally
static let partialSpeaker: Speaker    // .wally
static let badDataSpeaker: Speaker    // .gohan
// WrapUpView
static let speakers: [Speaker]        // [.gohan, .gohan, .gohan, .wally, .wally]
static let answerSpeaker: Speaker     // .wally
```

### Final texts (override 010 and 011 where they differ)
**Teach intro** (`TeachView.introLines`, 3 lines):
1. wally: `Beep! I'm ready to learn. Which tomatoes are good?`
2. gohan: `Look at each tomato: how red it is, how big it is, and whether it has holes.`
3. gohan: `Good tomatoes are red, big and have no holes. Drop each tomato in a basket!`

- Teach ask line (gohan): `Good or bad?`
- Teach ready line (wally): `I think I've got enough examples. Let's train!`
- Train start line (gohan): `Press Train and watch Wally's brain learn!`
- Train running line (wally): `Thinking… nudging my connections!`
- Train agree line (wally): `I agree with all your examples now!`
- Train retry line (the existing "still mix some up, train again?" line, any wording kept as is): wally.
- `-skipIntros` also skips the Teach intro (criterion 3 needs it); QA updates old tests that tapped it.
- Train help (`.brain` 6 lines, `.oops` lines): unchanged, all wally.
- Test start (wally): `New tomatoes I've never seen! Let's see what I learned.`
- Test perfect (wally): `6 of 6! I learned the idea, not just your examples!`
- Test partial (wally): `I got N of 6. More good examples would help me learn!`
- Test bad-data (gohan): `This Wally never saw a tomato with holes. Now it calls holey ones good!`

**Wrap-up lines** (`WrapUpView.lines`, 5):
1. gohan: `You trained a real neural network! Wally's brain has 21 numbers, and training nudged them until his guesses got good.`
2. gohan: `Good, varied examples matter. A robot that never saw a tomato with holes gets fooled.`
3. gohan: `Chatbots use the same idea, with billions of numbers, trained on tons of text to guess the next word.`
4. wally: `Your turn! I read a few sentences. Which word comes next? Good tomatoes are red and…`
5. wally: `The end. Thanks for teaching me!`
- Wrap answer line (wally): unchanged (`"<top>" came next most often in what I read. That's next-word guessing!`).

(Spec 010/011 strings not listed here stay as they are.)

### Accessibility identifiers
For each scene `<s>` in `teach`, `train`, `test`, `wrap`:

| Element | Identifier | Notes |
|---|---|---|
| Speaker's portrait | `<s>.gohan` when Gohan speaks, `<s>.wally` when Wally speaks | label `Gohan, an old farmer` / `Wally, a tiny robot`; only the current speaker's id exists |
| Name plate | `<s>.speaker` | text `GOHAN` or `WALLY` |
| Bubble text | `<s>.dialogue` | unchanged |

## Acceptance criteria
1. The speaker arrays and statics above have exactly the listed values; `TeachView.introLines`, `WrapUpView.lines` and the other lines equal the texts above.
2. UI, `-startStage teach` (no `-skipIntros`): line 1 shows `teach.speaker == WALLY` and `teach.wally` (label `Wally, a tiny robot`), `teach.gohan` absent; after the first tap line 2 shows `GOHAN`, `teach.gohan` (label `Gohan, an old farmer`), `teach.wally` absent; line 3 `GOHAN`.
3. UI, `-startStage teach -skipIntros`: the ask line `Good or bad?` shows `GOHAN`; after sorting all 6 the ready line shows `WALLY`.
4. UI, `-startStage train -skipIntros`: `train.dialogue` is `Press Train and watch Wally's brain learn!` with `GOHAN`; during a training round it is `Thinking…` with `WALLY`; when done `I agree with all your examples now!` with `WALLY`.
5. UI, Train tour (no `-skipIntros`): all 6 `.brain` lines and the `.oops` lines show `WALLY`.
6. UI, Test: start, perfect or partial lines show `WALLY`; the bad-data line shows `GOHAN`.
7. UI, Wrap-up: lines 1 to 3 show `GOHAN`, lines 4 and 5 show `WALLY`; the answer line after choosing a word shows `WALLY`.
8. In every scene, `<s>.speaker` is `GOHAN` exactly when `<s>.gohan` exists and `WALLY` exactly when `<s>.wally` exists; the other id is absent.
9. Spec 006 layout holds: the portrait and bubble are in the lower part, the name plate does not hide text, the Next arrow and the scene's buttons are at least 44×44 pt and do not overlap; the 24 pt gap above the bar stays.
10. Visual review (Design): matches `13-dialogue-*.png`; the name plate never clips the text with Dynamic Type; Wally's moods still react.
11. Specs 003 to 012 otherwise unchanged. QA updates the old tests that read `*.wally` or the old texts (listed in this spec).

## Out of scope
Icon (014), README (015), new scenes, sound, new help topics.
