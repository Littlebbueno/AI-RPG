# 009 · App icon

Issue: #15 · Round 2, item 4 · Owner: **Design** (art). Dev only adds the files to the asset catalog.
Visual reference: the icon itself, plus Design's sketches in `design/icon/`.

## Context
The app still has the empty Xcode icon. The player asked for a **beautiful, distinctive**
icon, and explicitly **not** the obvious one of Pip standing in the middle.
The icon should say "a tiny brain that learns about apples" at a glance.

**Product decisions**
- Design draws **3 sketches** in `design/icon/` (`sketch-1.png`, `sketch-2.png`,
  `sketch-3.png`, each 1024×1024, each with a 60×60 px preview next to it or in a
  `previews.png` sheet), then **picks one** and writes why in `design/README.md` (one
  short section). No one else approves the choice.
- Directions to explore (Design may adjust them):
  1. A pixel-art apple, cut open, with a tiny neural network (glowing nodes and links)
     where the seeds would be.
  2. A 3-column network made of pixels whose links glow and converge on an apple or a ✓.
  3. A pixel "circuit brain" shaped like an apple, with Pip's little antenna as the only
     robot detail.
- Rules: readable at 60 px (few elements, strong contrast), game palette, **no text**,
  100% original art (drawn in code or by hand in a pixel grid, nothing from the
  internet), **filled background** on the standard version (no transparency).
- Three appearances, coherent with each other:
  - **Standard:** full colour, opaque background.
  - **Dark:** same drawing on a dark background, foreground lightened for contrast. iOS
    allows a transparent background for this one.
  - **Tinted:** grayscale with a transparent or black background, so that iOS can tint it.
- Pixel art must stay crisp: export with nearest-neighbour scaling (whole-number scale
  from the pixel grid to 1024).

## User story
As a player, I find a charming pixel icon on my home screen that already hints at what
the game teaches, and it does not look like every other robot app.

## Contract
No Swift API and no accessibility identifiers.

Files (Design creates the PNGs; Dev or Design wires them):
- `AI RPG/Assets.xcassets/AppIcon.appiconset/AppIcon.png` (standard)
- `AI RPG/Assets.xcassets/AppIcon.appiconset/AppIcon-Dark.png`
- `AI RPG/Assets.xcassets/AppIcon.appiconset/AppIcon-Tinted.png`
- `Contents.json` keeps its 3 existing entries (universal, dark, tinted, 1024×1024) and
  adds the matching `"filename"` to each.
- Source kept in the repo: `design/icon/` (sketches, the chosen pixel grid or the script
  that draws it, and a 60 px preview of the final icon).

## Acceptance criteria
1. `AppIcon.appiconset/Contents.json` has exactly 3 images, each 1024×1024 universal iOS: one without `appearances`, one `luminosity: dark`, one `luminosity: tinted`, with filenames `AppIcon.png`, `AppIcon-Dark.png`, `AppIcon-Tinted.png`.
2. The 3 PNG files exist and are exactly 1024×1024 pixels (`sips -g pixelWidth -g pixelHeight`).
3. `AppIcon.png` has no transparent pixels (no alpha channel, or every pixel fully opaque).
4. `AppIcon-Tinted.png` is grayscale (R = G = B for every pixel, ignoring alpha).
5. `xcodebuild build` succeeds with no warning that mentions `AppIcon`.
6. The built app bundle contains the icon (`CFBundleIcons` / `CFBundlePrimaryIcon` present in the built `Info.plist`, and `Assets.car` contains `AppIcon`, checked with `assetutil --info`).
7. All existing tests still pass.
8. `design/icon/` has the 3 sketches and a 60 px preview; `design/README.md` names the chosen sketch and says why.
9. The PR shows a simulator **home screen** screenshot with the icon (light mode), plus dark and tinted if the simulator allows (Design checks these).
10. Visual review (Design + Revisor): readable at 60 px, no text, game palette, crisp pixels (no blur), not "Pip in the middle", and the 3 appearances read as the same icon.

## Review
Design owns this feature. QA checks criteria 1–7 only (build and files). Merge needs
`design-ok` + `code-ok`, as usual.

## Out of scope
Changing the home-screen name, a Liquid Glass `.icon` (Icon Composer) file, alternate
icons the player can choose, launch screen art.
