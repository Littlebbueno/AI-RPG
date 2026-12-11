# 006 · Pip's speech bubble at the bottom of the screen

Issue: #12 · Round 2, item 1 · Amends 003, 004, 005 (layout only)
Visual reference: Design updates `design/screens/` (files named `07-bubble-*.png`) and `design/README.md`.

## Context
The player tried the MVP. In every scene Pip and the speech bubble sit at the top of
the screen. The player wants Pip's dialogue at the **bottom**, like the text box of a
classic RPG, where the eyes and thumbs already are.

**Product decisions**
- Every scene with dialogue (Teach, Train, Test, Wrap-up) shows one **dialogue bar**
  near the bottom of the screen: Pip next to the speech bubble, with the bubble's tail
  pointing at Pip. The title screen has no dialogue and does not change.
- The scene content (apples, brain, cards, word choices) moves up to fill the top.
- Whether the action buttons sit just above or just below the dialogue bar is
  Design's call, but it must be the same in all four scenes. Nothing may overlap.
- The Teach "next" arrow (`teach.dialogueNext`) stays inside the bubble.
- In Wrap-up, Pip leaves the big sky spot and sits in the dialogue bar like in the
  other scenes. The sky band keeps its stars and hearts (Design may resize it).
- It is a layout change only: texts, logic, identifiers and accessibility labels
  stay exactly as in specs 003, 004 and 005. The Dev may (but does not have to)
  merge the four bubble implementations into one shared view.

## User story
As a player, I read what Pip says at the bottom of the screen, in every scene, while
the top of the screen shows what Pip is talking about.

## Contract
No new Swift API. Identifiers unchanged:

| Scene | Screen | Pip | Bubble text |
|---|---|---|---|
| Teach | `teach.screen` | `teach.pip` | `teach.dialogue` |
| Train | `train.screen` | `train.pip` | `train.dialogue` |
| Test | `test.screen` | `test.pip` | `test.dialogue` |
| Wrap-up | `wrap.screen` | `wrap.pip` | `wrap.dialogue` |

"Lower half" below means: the element's `frame.minY` is greater than or equal to
`app.windows.firstMatch.frame.midY`.

## Acceptance criteria
1. Launching with `-startStage teach`: `teach.dialogue` and `teach.pip` are in the lower half.
2. Launching with `-startStage train`: `train.dialogue` and `train.pip` are in the lower half.
3. Launching with `-startStage test`: `test.dialogue` and `test.pip` are in the lower half, before and after tapping `test.reveal`.
4. Launching with `-startStage wrapUp`: `wrap.dialogue` and `wrap.pip` are in the lower half on the first line and on the word line (after tapping `wrap.next` 3 times).
5. In each scene the bubble text and Pip are side by side: the vertical ranges of the `*.pip` frame and the `*.dialogue` frame overlap.
6. In each scene, the `*.dialogue` frame does not intersect the frame of any button of that scene that is on screen (`teach.dialogueNext` excepted, since it sits inside the bubble).
7. Every button that an earlier spec's tests tap is still hittable without scrolling on the team's simulators (docs/TEAM.md), in the same states as before (for example `train.train`, `teach.ripe`, `test.reveal`, `wrap.next`).
8. All texts, identifiers, labels and behaviour from specs 003, 004 and 005 are unchanged: all their existing tests still pass.
9. Same dialogue bar look in all four scenes, tail pointing at Pip, nothing clipped on the team's iPhones and on an iPad simulator (visual review against Design's reference).
10. With Dynamic Type at the largest standard size (not accessibility sizes), the longest line of each scene is fully readable without being cut off (visual review).

## Out of scope
New dialogue texts, help for the oops meter (007), explaining the brain diagram (008).
