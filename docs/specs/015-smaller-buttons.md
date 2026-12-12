# 015 · Smaller button text

Issue: #43 · Round 5, item 3 · Amends 002 (button style) · Independent of 013 and 014

## Context
Owner feedback: the text on the big buttons (TRAIN, TEST PIP and similar) can be a bit
smaller. **Design picks the size.** It must stay readable and accessible. No new buttons,
no new screens, no layout redesign.

Today: every `PixelButtonStyle` button is `AIRPGTheme.Layout.buttonHeight` 68 pt high; the
label is pixel text at `PixelScale.icon` (3, glyph 21 pt tall) on most buttons and at
`PixelScale.text` (4, glyph 28 pt tall) on **Start**.

## Contract

### Design tokens (`AIRPGTheme`, Design chooses the values inside these bounds)
```swift
// PixelScale
static let button: CGFloat        // pixel-font scale of every button label; integer, 2 or 3
// Layout
static let buttonHeight: CGFloat  // multiple of 4, between 52 and 64 (was 68)
```
- Every button drawn with `PixelButtonStyle` uses `PixelScale.button` for its `PixelText`
  label: Start, Train Pip, Undo, Train, Test Pip, Next, Play again, the Test scene buttons
  (reveal, next) and the Teach baskets' labels. Nothing else changes in those views.
- **Start** goes from 4 to `PixelScale.button` (so at most 3). No button label gets bigger.
- `PixelScale.text` and `PixelScale.icon` keep their values (other texts use them).
- Accessibility: pixel text keeps scaling with the user's text size setting (`PixelFont`
  `scaledPixel`); every button stays at least **44 × 44 pt**; label contrast is unchanged;
  `accessibilityLabel`s and identifiers are unchanged.

## Acceptance criteria
1. `AIRPGTheme.PixelScale.button` is an integer 2 or 3; `AIRPGTheme.Layout.buttonHeight` is a multiple of 4 in 52...64 and smaller than 68.
2. `PixelScale.text == 4` and `PixelScale.icon == 3` are unchanged.
3. UI, every screen: each button (`title.start`, `teach.undo`, `teach.train`, `teach.best`, `teach.notBest` or `teach.ripe` / `teach.notYet` if 014 is not in yet, `train.train`, `train.test`, `test.reveal`, `test.next`, `wrap.next`, `wrap.playAgain`) exists, is hittable, has a frame at least 44 pt high and 44 pt wide. The buttons that are not baskets are at most `buttonHeight` + 8 pt high (the pressed offset).
4. UI: the buttons still work as before (Start opens Teach; Train Pip is enabled after 6 apples; Train runs; Test Pip opens Test; Next and Play again behave as before). Identifiers and accessibility labels are unchanged.
5. UI, iPhone SE size class and the iPad window: no button label is clipped or wrapped; the dialogue bar and the other controls on each screen are not pushed off screen by the smaller buttons.
6. Visual review (Design): label glyphs are visibly smaller than before on Start and a bit smaller or equal elsewhere, still readable at arm's length on a phone; the screens still look balanced; the Dynamic Type check passes (largest accessibility size does not break the buttons).
7. Specs 002 to 014 behaviour unchanged otherwise.

## Out of scope
New buttons, colours, the dialogue arrow button, the `?` help buttons, new screens, other text sizes.
