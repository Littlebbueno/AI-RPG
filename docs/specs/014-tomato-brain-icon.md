# 014 · Tomato-brain app icon

Issue: #24 · Round 3, item 5 · Replaces the icon of 009 · Independent of 010 to 013 (no code)

## Context
The app icon is still the cut apple with a 2-2-1 network (spec 009). The game is about
tomatoes now, so the icon becomes a **cut tomato with a small neural network inside**
("tomato-brain"). Same idea, same style as 009: original pixel art, flat colours, a
strong silhouette that reads at 60 px. Not a copy of any existing icon or character, and
no Gohan or Wally in it.

## Contract
- **Design owns the art.** New files in `design/icon/`, replacing the 009 ones:
  `AppIcon.png` (default), `AppIcon-Dark.png`, `AppIcon-Tinted.png`, each **1024×1024
  PNG, opaque, no transparency, no rounded corners** (iOS rounds them). Keep a preview
  `final-preview-60.png` and, if Design wants to compare, up to 3 sketches
  (`sketch-1..3.png`). Design picks the best sketch alone and says which.
- Default: a red tomato cut open, green leaves on top, a small network (2 inputs, 2 hidden,
  1 output, like 009 or 3-4-1 if it stays readable) drawn on the cut face in light dots and
  lines, on the same cream/blue background family as the game.
- Dark: darker background, same tomato, nodes keep strong contrast.
- Tinted: greyscale, high contrast, readable when iOS tints it (tomato light, network dark).
- **Dev** copies the three PNGs to `AI RPG/Assets.xcassets/AppIcon.appiconset/` with the
  **same file names**; `Contents.json` does not change. No other file changes.

## Acceptance criteria
1. The three files exist in `design/icon/` and in `AppIcon.appiconset/`, byte-identical.
2. Each file is a 1024×1024 PNG with no alpha channel (or fully opaque).
3. The three files differ from each other, and none is identical to the 009 icon.
4. `AppIcon.appiconset/Contents.json` is unchanged and still lists the same three file names.
5. The project builds (`xcodebuild build`).
6. Visual review (Design): the preview at 60 px shows a tomato with a network, readable and not a copy of the apple; dark and tinted versions are legible.
7. No apple left in the icon.

## Out of scope
Splash screens, in-game art, README (015), any code or tests. QA only checks criteria 1 to 5 from files and the build.
