//  AIRPGTheme.swift
//  AI RPG design tokens. Copy the whole design/tokens folder into the app target.
//  Colours live in AIRPGPalette.swift (generated), sprites in PixelArt.swift (generated).
//  Visual direction: design/README.md.

import SwiftUI

nonisolated enum AIRPGTheme {

    // MARK: Pixel grid
    /// Points per *art pixel*. Everything snaps to a 4 pt grid (1 art pixel at 1x sprite scale).
    enum PixelScale {
        /// Base grid unit: one art pixel of UI chrome (borders, notches).
        static let unit: CGFloat = 4
        /// Small icons in lists and meters (12 px fruit -> 36 pt).
        static let icon: CGFloat = 3
        /// Default in-scene sprites (16 px robot -> 64 pt).
        static let sprite: CGFloat = 4
        /// Large scene character (robot on Teach/Train/Test scenes: 16 px -> 128 pt).
        static let large: CGFloat = 8
        /// Hero robot on the title screen (16 px -> 192 pt).
        static let hero: CGFloat = 12
        /// Pixel-font headings (7 px glyph -> 28 pt tall).
        static let text: CGFloat = 4
        /// Every PixelButtonStyle label, Start and the Teach baskets too (spec 015: 7 px glyph -> 14 pt tall).
        static let button: CGFloat = 2
        /// Logo text on the title screen (7 px glyph -> 56 pt tall).
        static let logo: CGFloat = 8
    }

    // MARK: Spacing (multiples of the 4 pt grid)
    enum Spacing {
        static let xxs: CGFloat = 4
        static let xs: CGFloat = 8
        static let s: CGFloat = 12
        static let m: CGFloat = 16
        static let l: CGFloat = 24
        static let xl: CGFloat = 32
        static let xxl: CGFloat = 48
        /// Screen edge padding on iPhone.
        static let screen: CGFloat = 24
    }

    // MARK: Shapes
    enum Shape {
        /// Panel/button border thickness (1 art pixel).
        static let border: CGFloat = 4
        /// Bottom "depth" shade inside panels and buttons (2 art pixels).
        static let depth: CGFloat = 8
        /// Size of the notched (cut) corner. No rounded corners anywhere: pixel art.
        static let notch: CGFloat = 4
    }

    // MARK: Layout
    enum Layout {
        /// Minimum tap target (Apple HIG).
        static let minTap: CGFloat = 44
        /// Primary button height (spec 015: was 68; 56 keeps the 44 pt tap target with room to spare).
        static let buttonHeight: CGFloat = 56
        /// Content is centred and capped on iPad.
        static let maxContentWidth: CGFloat = 560
        /// Spec 016: side margin at accessibility text sizes (default sizes keep their margins).
        static let accessibilityMargin: CGFloat = 16
    }

    // MARK: Large text (spec 016)
    /// Values for Dynamic Type accessibility sizes (AX1...AX5). Default sizes do not change.
    enum LargeText {
        /// Pip in the dialogue bar at accessibility sizes. Phone: 4 (default bar keeps its size).
        static let pipScalePhone: CGFloat = 4
        /// iPad keeps a bigger Pip at accessibility sizes.
        static let pipScalePad: CGFloat = 8
        /// The speech bubble is at most this share of the screen height (spec cap: 45 %).
        /// Snap the text viewport to whole lines; the text scrolls with an indicator,
        /// and the next arrow sits in its own row so it is never covered.
        static let bubbleMaxFraction: CGFloat = 0.42
        /// Hero Pip on the title at accessibility sizes (phone).
        static let titleHeroScale: CGFloat = 8
    }

    // MARK: Short phones (spec 016, AC11 option a)
    /// iPhone SE and other windows shorter than `maxHeight`, at default text sizes only.
    /// iPhone 17 and iPad (taller windows) keep every default value pixel-identical.
    enum ShortPhone {
        /// Applies when the window height is below this (SE = 667).
        static let maxHeight: CGFloat = 700
        /// Dialogue bar Pip (was 6): 22 rows x 4 = 88 pt tall, 64 pt wide, so the bubble gains 32 pt of width.
        static let pipScale: CGFloat = 4
        /// Title: logo (was 8), hero Pip (was 12), mini network neurons (was 4).
        static let titleLogoScale: CGFloat = 6
        static let titleHeroScale: CGFloat = 8
        static let titleNeuronScale: CGFloat = 3
        /// Train: smallest brain panel height (was 150). The panel still grows into spare room.
        static let trainBrainMinHeight: CGFloat = 120
        /// Test cards: the right/wrong mark (was icon 3) so "Not best" fits on 3 columns without "Not b...".
        static let testMarkScale: CGFloat = 2
    }

    // MARK: Focus mode (spec 018): brain explained alone, centred
    /// Train during a `.brain` / `.learning` help line: everything but train.brain and the dialogue
    /// bar fades out, the brain panel centres in [top safe area, top of train.dialogue] and grows.
    enum Focus {
        /// One fade for hide/show and the move to the centre (easeInOut). Reduce Motion: no animation.
        static let fade: Double = 0.25
        /// Panel width = min(window width - 2 x side margin, maxWidth). Margin: Spacing.screen (24),
        /// Layout.accessibilityMargin (16) at AX sizes.
        static let maxWidth: CGFloat = 560
        /// Network area height = min(width x maxAspect, free height - rows - 2 x Spacing.m),
        /// never below the normal Train value (Layout.minHeight; ShortPhone.trainBrainMinHeight on SE).
        static let maxAspect: CGFloat = 0.85
        /// iPad (regular width): neurons at 6 (48 pt) and every focus size x1.5 (art px = 6 pt).
        static let neuronScalePad: CGFloat = 6
        static let padFactor: CGFloat = 1.5
        /// Text inside the focus panel is capped here, so the diagram keeps its labelled layout;
        /// the bubble keeps the full size (AX5) and VoiceOver reads every value.
        static let panelMaxTextSize: DynamicTypeSize = .xxxLarge
        /// SE (ShortPhone.maxHeight) at AX sizes: bubble max height while in focus (LargeText is 0.42).
        static let compactBubbleMaxFraction: CGFloat = 0.36
    }

    // MARK: How Pip learns (spec 019): stage visuals inside the focus panel
    /// Rows added under the legend on .learning lines 1-4 (phone pt; x Focus.padFactor on iPad).
    enum Learning {
        /// Gauge row: track 0% (not best) ... 100% (best), "me" marker = output, "you" flag = label.
        static let gaugeHeight: CGFloat = 84
        static let trackHeight: CGFloat = 8
        static let meMarker = CGSize(width: 20, height: 24)     // ink rim, glow fill, glowLight 4 pt core
        static let flagPole = CGSize(width: 4, height: 32)      // cream
        static let flagPennant = CGSize(width: 16, height: 12)  // tealLight (best) / coral (not best)
        static let gapCell: CGFloat = 4                         // coral checker between me and you
        /// Step marker row: 4 numbered badges joined by a dotted line + loop arrow back to 1.
        static let stripHeight: CGFloat = 80
        static let badge: CGFloat = 44
        static let badgeGap: CGFloat = 12
        static let loopLine: CGFloat = 4
        /// Signal pulse (guess): 12 pt glowLight square with 4 pt glow tips, only on lines with
        /// BrainVisual.thickness >= 2.
        static let pulse: CGFloat = 12
        /// Loop lengths in seconds (the animation repeats while the line is on screen).
        static let guessLoop: Double = 1.8      // 0-0.6 in->hidden, 0.6-1.2 hidden->out, 1.2 answer + me
        static let checkLoop: Double = 1.6      // 0-0.4 gap fills from me, blinks 2x, hold
        static let nudgeLoop: Double = 2.0      // 0-0.5 now, 0.5-1.0 flash, 1.0 after state, hold
        static let repeatBadge: Double = 0.4    // badges 1-4 light in turn = one lap
        static let markerSlide: Double = 0.3
        /// Nudge: one real training step on a scratch copy, the shown apple (train.example.0) only;
        /// the `nudgeLines` lines with the biggest real change move one thickness step
        /// (thicker if |w| grew, thinner if it shrank).
        static let nudgeSteps = 1
        static let nudgeLines = 4
        /// Repeat: laps show the same scratch copy after these cumulative steps; then restart.
        static let repeatLaps = [0, 1, 3, 12]
    }

    // MARK: Typography
    /// Body copy uses SF Rounded so it supports Dynamic Type. Pixel font (PixelText) is only
    /// for the logo, scene titles, button labels and short shouts like "OOPS".
    enum Typography {
        static let title = Font.system(.title2, design: .rounded).weight(.bold)
        static let headline = Font.system(.headline, design: .rounded).weight(.bold)
        static let body = Font.system(.body, design: .rounded).weight(.medium)
        static let callout = Font.system(.callout, design: .rounded).weight(.medium)
        static let caption = Font.system(.caption, design: .rounded).weight(.semibold)
        /// Numbers that change during training (oops value, accuracy).
        static let number = Font.system(.headline, design: .rounded).weight(.bold).monospacedDigit()
        /// Spec 016: pixel-font labels (PixelText) may grow with Dynamic Type up to this factor,
        /// rounded to whole pixels: button labels 2 -> 3, text 4 -> 6. Never more, so they stay crisp.
        static let pixelTextMaxScale: CGFloat = 1.5
    }

    // MARK: Motion
    /// Pixel art moves in steps: prefer short, snappy animations; respect Reduce Motion.
    enum Motion {
        static let tap: Double = 0.08
        static let standard: Double = 0.25
        static let scene: Double = 0.4
        /// Robot idle bob: move 1 art pixel up/down every `idleStep` seconds.
        static let idleStep: Double = 0.5
        /// Antenna bulb / neuron pulse period.
        static let pulse: Double = 0.9
        static let snappy = Animation.spring(response: 0.25, dampingFraction: 0.7)
    }

    // MARK: Semantic colours (use these in views, not raw palette names)
    enum Colors {
        static let background = Palette.cream
        static let surface = Palette.paper
        static let surfaceShade = Palette.sand
        static let outline = Palette.ink
        static let textPrimary = Palette.ink
        static let textSecondary = Palette.dusk
        static let textOnDark = Palette.cream
        static let skyTop = Palette.dusk
        static let skyMiddle = Palette.lavender
        static let ground = Palette.sand
        static let grass = Palette.leaf

        static let primary = Palette.teal
        static let primaryShade = Palette.tealDark
        static let primaryHighlight = Palette.tealLight
        static let secondary = Palette.paper
        static let secondaryShade = Palette.sand
        static let disabled = Palette.lavender
        static let disabledText = Palette.dusk

        /// Network visualisation. Never rely on colour alone:
        /// positive weight = solid line, negative = dashed line, strength = thickness.
        static let neuronActive = Palette.glow
        static let neuronCore = Palette.glowLight
        static let neuronIdle = Palette.stone
        static let weightPositive = Palette.tealDark
        static let weightNegative = Palette.coral
        static let weightWeak = Palette.stone
        /// The brain panel on the Train scene is dark (night); on it, positive weights use tealLight.
        static let brainBackground = Palette.night
        static let weightPositiveOnDark = Palette.tealLight
        static let brainLabel = Palette.cream

        /// Oops meter (loss): filled segments in coral + the number + a label.
        static let oops = Palette.coral
        static let oopsEmpty = Palette.sand
        static let success = Palette.leafDark
        static let ripe = Palette.appleRed
        static let notYet = Palette.appleGreen
    }

    // MARK: Network drawing
    enum Network {
        /// Weight line thickness in points for |w| mapped to 0...1.
        static let minLineWidth: CGFloat = 2
        static let maxLineWidth: CGFloat = 12
        /// Line width in points for a `BrainVisual.thickness` step (1 → 4, 2 → 8, 3 → 12).
        static func lineWidth(forThickness step: Int) -> CGFloat {
            CGFloat(min(max(step, 1), 3)) * 4
        }
        /// Dash pattern for negative weights.
        static let negativeDash: [CGFloat] = [8, 8]
        /// Neuron sprite drawn at this scale (8 px -> 32 pt).
        static let neuronScale: CGFloat = 4
    }

    // MARK: Apples
    /// Apple size is shown by integer sprite scale (12 px apple), same buckets as
    /// Apple.spokenDescription: small < 1/3, medium < 2/3, else big.
    enum AppleScale {
        static let small: CGFloat = 6    // 72 pt
        static let medium: CGFloat = 8   // 96 pt
        static let big: CGFloat = 10     // 120 pt
        static func forSize(_ size: Double) -> CGFloat {
            size < 1.0 / 3.0 ? small : (size < 2.0 / 3.0 ? medium : big)
        }
        /// Test scene cards (spec 005): 48 / 60 / 72 pt apples on 116 pt cards.
        static func forCard(_ size: Double) -> CGFloat {
            size < 1.0 / 3.0 ? 4 : (size < 2.0 / 3.0 ? 5 : 6)
        }
        /// Small "Unvaried Pip" cards: 24 / 36 / 48 pt apples on 56 pt cards.
        static func forMiniCard(_ size: Double) -> CGFloat {
            size < 1.0 / 3.0 ? 2 : (size < 2.0 / 3.0 ? 3 : 4)
        }
    }
}
