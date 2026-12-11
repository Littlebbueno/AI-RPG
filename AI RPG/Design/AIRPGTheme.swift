//  AIRPGTheme.swift
//  Root of the design tokens. PROVISIONAL (Dev): replace with Design's file
//  once `design/tokens` publishes the theme root on main.

import SwiftUI

enum AIRPGTheme {
    /// Body text: SF Rounded with Dynamic Type.
    enum Typography {
        static let title = Font.system(.title2, design: .rounded).weight(.bold)
        static let subtitle = Font.system(.title3, design: .rounded).weight(.semibold)
        static let body = Font.system(.body, design: .rounded)
        static let button = Font.system(.headline, design: .rounded).weight(.bold)
        static let caption = Font.system(.caption, design: .rounded)
    }

    /// Size of one art pixel in points.
    enum PixelScale {
        static let text: CGFloat = 3
        static let logo: CGFloat = 6
        static let sprite: CGFloat = 4
        static let hero: CGFloat = 8
    }

    enum Spacing {
        static let xs: CGFloat = 4
        static let s: CGFloat = 8
        static let m: CGFloat = 16
        static let l: CGFloat = 24
        static let xl: CGFloat = 40
    }

    enum Radius {
        static let button: CGFloat = 6
        static let panel: CGFloat = 10
    }

    enum Motion {
        /// Seconds between Pip's blinks while idling.
        static let blinkInterval: Double = 3
        /// How long the eyes stay closed.
        static let blinkDuration: Double = 0.18
    }
}
