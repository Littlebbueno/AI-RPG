# 012 · Gohan and the opening story

Issue: #22 · Round 3, item 3 · Builds on 010 and 011 · Amends 002 (title, GameFlow) and 006 (dialogue bar)
Visual reference: `design/screens/11-gohan-sheet.png`, `11-opening-1.png`, `11-opening-2.png`, `11-opening-3.png`, `design/README.md` section "Round 3: Gohan…". Design adds `design/screens/12-title-*.png` (new title with Gohan).

## Context
The game now starts with a short story. **Gohan**, a kind, tired old tomato farmer, is
fed up with sorting good tomatoes from bad ones by hand. At night he builds a little
robot, **Wally**. In the morning Wally wakes up and asks the player to help teach him.
Gohan tells the story; Wally talks only when he wakes up.

**Product decisions**
- New stage **`.story`** between `.title` and `.teach`: 3 scenes (sunset, night, morning),
  7 lines, one tap each. About 20 seconds.
- Speaker rule: the speaker's picture sits in the dialogue bar's left slot (Gohan
  portrait, or Wally), with a **name tab** on the bubble: `GOHAN` (indigo) or `WALLY` (teal).
  Same bubble, font and next arrow as spec 006. The scene art fills the upper part.
- The story plays **once per app launch**: Play again goes from the end screen to the
  title and then straight to Teach. A **Skip story** button is always available.
- `-skipIntros` also skips the story (title → teach), so tests of later scenes keep working.
- The title screen shows Gohan (new look by Design); the name stays `Wally Learns`.
- Gohan's look is Design's (round dot eyes in every mood, no hat, no caricature, no
  accent in the text). Gohan speaks in plain, warm, short sentences.

## Contract

### Core (`AI RPG/Core/`, `nonisolated` + `Sendable`)

```swift
nonisolated enum Speaker: String, Sendable {
    case gohan, wally
    /// "GOHAN" / "WALLY"
    var displayName: String { get }
}

nonisolated enum StoryScene: String, CaseIterable, Sendable {
    case sunset, night, morning
}

nonisolated struct StoryLine: Equatable, Sendable {
    let speaker: Speaker
    let scene: StoryScene
    let text: String
}

nonisolated enum Story {
    /// The 7 opening lines, in order.
    static let opening: [StoryLine]
}
```

`Story.opening` (speaker · scene · text):
1. gohan · sunset · `So many tomatoes this year… and my old back is so slow.`
2. gohan · sunset · `Sorting good tomatoes from bad ones takes me all day.`
3. gohan · night · `I have an idea! A little robot could sort them for me.`
4. gohan · night · `A few screws, a tiny brain… and there!`
5. wally · morning · `Beep! Hello? My brain is brand new. I know nothing yet.`
6. gohan · morning · `Good morning, Wally! Let's pick good tomatoes to teach you.`
7. gohan · morning · `Will you help me choose? Wally learns from examples.`

### GameFlow changes (amends 002/003/007)

```swift
nonisolated enum GameStage: Int, CaseIterable, Sendable {
    case title, story, teach, train, test, wrapUp      // launchName of .story is "story"
}
// in GameFlow:
/// false on a new GameFlow. Not reset by restart().
private(set) var hasSeenStory: Bool
func markStorySeen()
init(stage: GameStage = .title, hasSeenTrainIntro: Bool = false, hasSeenStory: Bool = false)
```
- `advance()` from `.title` goes to `.story`, or straight to `.teach` when `hasSeenStory`.
  From `.story` it goes to `.teach` and sets `hasSeenStory = true`. Other stages as before.
- `-skipIntros` makes the app start with `hasSeenTrainIntro == true` **and** `hasSeenStory == true`.
- `-startStage story` shows the story from line 1.

### Screen (`story.*`)
- Top: the scene (`sunset`, `night`, `morning`), per Design's references. Night shows Wally
  asleep on the workbench (`wallySleeping`); the morning scene shows Wally awake (`wally`)
  from line 5 on.
- Bottom: dialogue bar as in 006. Portrait = Gohan portrait (mood chosen by Design per
  line) or Wally; the name tab shows `Speaker.displayName`.
- `story.next` advances one line; on the last line it moves to Teach (`flow.advance()`).
- `story.skip`: small button (top right, safe area respected, at least 44×44 pt),
  marks the story seen and moves to Teach.

### Title screen (amends 002)
Gohan stands on the left on the grass, Wally in the middle, a tomato plant on the right,
instead of the apple basket and crate props. Design draws it.

### Accessibility identifiers

| Element | Identifier | Notes |
|---|---|---|
| Story container | `story.screen` | |
| Scene art | `story.scene` | `accessibilityValue` = the scene `rawValue` (`sunset`, `night`, `morning`); label per scene: `Sunset in the tomato field`, `Night: Gohan builds a robot`, `Morning in the tomato field` |
| Speaker's picture | `story.portrait` | label `Gohan, an old farmer` or `Wally, a tiny robot` |
| Name tab | `story.speaker` | text `GOHAN` or `WALLY` |
| Bubble text | `story.dialogue` | exact lines above |
| Next arrow | `story.next` | button, label `Next`, at least 44×44 pt |
| Skip button | `story.skip` | button, label `Skip story` |
| Title: Gohan | `title.gohan` | label `Gohan, an old farmer`; `title.wally` stays |

## Acceptance criteria
1. `Story.opening` has 7 lines with exactly the texts above; speakers are gohan ×4, wally ×1 (line 5), gohan ×2; scenes are sunset ×2, night ×2, morning ×3.
2. `Speaker.gohan.displayName == "GOHAN"`, `Speaker.wally.displayName == "WALLY"`. `GameStage(launchName: "story") == .story` and `GameStage.allCases == [.title, .story, .teach, .train, .test, .wrapUp]`.
3. `GameFlow()`: `hasSeenStory == false`; `advance()` gives `.story`, `advance()` again gives `.teach` and `hasSeenStory == true`; `restart()` keeps `hasSeenStory`.
4. `GameFlow(stage: .title, hasSeenStory: true).advance()` gives `.teach`.
5. `-startStage story`: `story.screen` exists; `story.dialogue` is line 1; `story.speaker` is `GOHAN`; `story.portrait` label is `Gohan, an old farmer`; `story.scene` value is `sunset`.
6. Tapping `story.next` six times walks through lines 2 to 7; the scene values are sunset, night, night, morning, morning, morning for lines 2–7; line 5 shows `WALLY` with portrait label `Wally, a tiny robot`; all other lines show `GOHAN`.
7. Tapping `story.next` on line 7 shows `teach.screen`; `story.screen` is gone.
8. Tapping `story.skip` on any line shows `teach.screen`.
9. `-startStage title`, tap `title.start`: `story.screen` appears (no `-skipIntros`). With `-skipIntros`: `teach.screen` appears directly. `-startStage teach` still works as before.
10. After the story (or Skip), going through the game to the end and tapping `wrap.playAgain` then `title.start` shows `teach.screen`, not the story.
11. `title.gohan` exists with its label, next to `title.wally`; both `title.start`, `title.name` (`Wally Learns`) and `title.subtitle` are unchanged.
12. `story.dialogue` and `story.portrait` are in the lower half of the window; `story.next` and `story.skip` are at least 44×44 pt and do not overlap the bubble text.
13. Visual review (Design): matches `11-opening-*.png` and the new title; Gohan's dot eyes in every mood, no hat, no caricature; the bubble holds every line without clipping on the team's iPhones and on an iPad; Wally asleep at night and awake in the morning.
14. All behaviour of earlier specs is unchanged (with `-skipIntros` where needed).

## Out of scope
Splitting Gohan/Wally dialogue inside Teach, Train, Test and Wrap-up (013), the icon (014),
README (015), sound, animations beyond the existing idle, saving "story seen" to disk.
