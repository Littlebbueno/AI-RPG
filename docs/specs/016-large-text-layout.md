# 016 · Layout holds at the largest text size (Dynamic Type up to AX5)

Issue: #44 · Round 6 · Amends 002, 003, 004, 005, 006, 008 · Pip and apples stay · No new content, characters or screens

## Context
Design found, and the Dev confirmed on main before round 5, that at the largest Dynamic Type
size (AX5) on iPhone the layout breaks (screenshots: `Shared/ai-rpg/screenshots/round5/iphone-bigtext-*.png`):
- **Title**: the PIP / LEARNS logo and the tagline run off the right edge; Start is pushed off screen.
- **Train**: the brain labels ("What Pip sees", "Thinking", "Answer", `redness`, `damage`, `best?`) pile on top of each other and are cut ("..."); the legend is cut; the Oops row and "Oops = ..." are cut; the dialogue bubble is a narrow column cut at the bottom.
- **Teach**: "0 of 12 apples sorted" is cut; the basket labels collide with the Undo / Train Pip buttons and the buttons run off the right edge; the bubble is a narrow column that is cut.
Root causes: pixel text (`PixelText`) grows without a cap; fixed-width rows; Pip stays 128 pt wide so the
bubble gets a sliver; the brain labels have no room.

The owner approved fixing it. **At default text sizes nothing changes** (same look, same layout).
Design chooses the exact layouts below and writes the reference; the contract fixes what must hold.

## Contract

### Rules for every screen (Title, Teach, Train, Test, Wrap-up)
At every text size up to AX5, on the smallest supported iPhone (iPhone SE 3rd generation, 375 × 667 pt)
and on iPad:
1. **No sideways overflow**: every element's frame lies inside the screen's width; nothing is clipped at the left or right edge.
2. **No overlap**: text elements and buttons on a screen do not overlap each other (frames do not intersect; amended: in tests, only the visible part counts, so intersect each frame with the visible rectangle of the scroll area, or consider only on-screen/hittable elements, before comparing; the pinned buttons and the bubble never intersect each other, and nothing visible intersects what is pinned), except a text on its own panel or a sprite inside its own button.
3. **No truncated text**: texts wrap to more lines (or the area scrolls) instead of ending with "...".
4. **Every button stays reachable and at least 44 × 44 pt**: visible on screen, or visible after scrolling the scene's scroll area (it never needs sideways scrolling).
5. **Default sizes unchanged.**

### Design tokens and layout (Design chooses the values inside these bounds)
- **Pixel text cap** (`PixelText`, spec 002): the Dynamic Type factor that scales pixel text is capped.
```swift
// AIRPGTheme.Typography
static let pixelTextMaxScale: CGFloat   // 1.0 ... 1.5; PixelText scale = pixelSize * min(scaledFactor, pixelTextMaxScale)
```
  At default sizes the factor is 1, so default pixel text is unchanged. Logo and button labels use the same cap. If the logo is still wider than its row it shrinks to fit (it never runs off screen).
- **Dialogue bar** (`DialogueBar`, spec 006): at accessibility text sizes (`DynamicTypeSize.isAccessibilitySize`) Pip is drawn smaller so the bubble gets most of the width, and the bubble text is **scrollable** when it is taller than the bubble's maximum height. The bubble's maximum height is at most 45 % of the screen height. The "next" arrow (`teach.dialogueNext`, Train help next) stays visible and tappable at all times, also when the text is long.
```swift
// DialogueLayout
static func pipScale(_ size: CGSize, accessibilitySize: Bool = false) -> CGFloat
// accessibilitySize == false: exactly the current result (12 on big iPad, 6 on short windows, else 8).
// accessibilitySize == true on a window narrower than 700 pt: at most 4.
```
- **Brain labels** (`train.brainInput.red`, `train.brainInput.damage`, `train.brainOutput`, spec 008, 010): at accessibility sizes they are shown as **one column** of readouts below (or beside) the diagram, one per line, each as before (`redness NN%`, `damage NN%`, `best? NN%`) and each wrapping if needed, never overlapping the diagram or each other. The diagram still lights its neurons. The part titles ("What Pip sees", "Thinking", "Answer") may move into that column. Identifiers and accessibility labels are unchanged; the tour highlights (`focus`) of spec 008 still point at the right part.
- **Legend** (`train.brainLegend`) wraps onto several lines instead of being cut. **Oops row** (`train.oops`, `train.oopsCaption`, `train.steps`) wraps or stacks so every value is readable.
- **Teach**: the progress text (`teach.progress`) wraps; the two baskets and the two action buttons may stack in one column (basket label under its basket, never on top of the buttons); the scene scrolls vertically if it is taller than the space above the dialogue bar.
- **Title**: the logo, tagline and Start (`title.start`) fit the width; the stage may scroll vertically but Start is reachable without sideways scrolling.
- **Test and Wrap-up**: the answer cards and word buttons may stack in one column; the scene scrolls vertically above the dialogue bar.
- Do not change texts, ids, labels, colours or any default-size dimension. No new screens or content.

### How tests set the size
UI tests launch with `-UIPreferredContentSizeCategoryName UICTContentSizeCategoryAccessibilityExtraExtraExtraLarge` (AX5), `...AccessibilityLarge` (AX3) and no argument (default), together with the usual `-startStage <stage> -skipIntros`.

## Acceptance criteria
1. `AIRPGTheme.Typography.pixelTextMaxScale` exists and is between 1.0 and 1.5.
2. `DialogueLayout.pipScale(CGSize(width: 375, height: 667), accessibilitySize: false)` equals the value of the old `pipScale` for the same size (6); `CGSize(390, 844)` gives 8; `CGSize(820, 1180)` gives 12. With `accessibilitySize: true` the sizes 375 × 667 and 390 × 844 give at most 4; 820 × 1180 gives at most 8.
3. UI, iPhone SE, AX5, each of `title`, `teach`, `train`, `test`, `wrapUp`: every element that has an accessibility identifier (screen elements, texts, buttons) has `frame.minX >= 0` and `frame.maxX <= screen width`.
4. UI, iPhone SE, AX5, Title: `title.name`, `title.subtitle` and `title.start` exist; `title.start` is hittable (after scrolling the scene if needed) and at least 44 × 44 pt; tapping it opens Teach.
5. UI, iPhone SE, AX5, Teach: `teach.progress`, `teach.best`, `teach.notBest`, `teach.undo`, `teach.train` do not intersect each other or `teach.dialogue`; each button is reachable (hittable after scrolling the scene if needed) and at least 44 × 44 pt; after 6 sorted apples `teach.train` is enabled; tapping `teach.best` sorts the apple and `teach.progress` updates.
6. UI, iPhone SE, AX5, Train: `train.brainInput.red`, `train.brainInput.damage`, `train.brainOutput`, `train.brainLegend`, `train.oops`, `train.steps`, `train.train`, `train.test` and `train.dialogue` do not intersect each other; `train.train` and `train.test` are reachable and at least 44 × 44 pt; their accessibility labels are unchanged (`redness NN%`, `damage NN%`, `best? NN%`).
7. UI, iPhone SE, AX5, Train: tapping the brain `?` shows the six lines in order with the next arrow reachable; the full text of every line can be read (the bubble scrolls) and `train.dialogue` is at most 45 % of the screen height.
8. UI, iPhone SE, AX5, Test and Wrap-up: `test.reveal`, `test.next`, `wrap.next`, `wrap.playAgain` and the word buttons are reachable (after scrolling if needed), at least 44 × 44 pt, and do not intersect each other or the dialogue.
9. UI, iPad (any size class), AX5, all five screens: criteria 3 to 8 hold the same way (frames inside the screen, no intersections, buttons reachable).
10. UI, iPhone SE, AX3 (`AccessibilityL`), Teach and Train: criteria 3, 5 and 6 hold.
11. UI, default text size (no argument), iPhone SE and iPad: the existing UI tests for specs 002 to 015 still pass unchanged (amended: on iPhone 17 and iPad the default layout stays pixel-identical; on iPhone SE, windows under 700 pt tall, the default layout may be tightened, for example smaller Pip scale or spacing, so the 6 tests that fail there today pass: `TitleScreenUITests.testTitleFitsOnScreenInPortrait`, `DialogueBarUITests.testTrainDialogueBar`, the four `BrainHelpUITests`), and `train.example.<i>` buttons are still at least 44 × 44 pt.
12. Visual review (Design): at default size every screen looks as before (side by side with the round 5 captures); at AX5 on the iPhone SE nothing is cut, overlapped or off screen; text is readable; the Title logo fits; the Train brain stays readable with the one-column labels; the bubble scrolls and its arrow stays visible.
13. Specs 002 to 015 behaviour unchanged otherwise.

## Out of scope
New content, characters or screens; changing texts, ids or colours; landscape layouts; Dynamic Type below the default; a settings screen for text size; the code of the network.
