//  PixelComponents.swift
//  AI RPG reusable pixel UI pieces (visual only, no game logic). See design/screens/00-components.png.

import SwiftUI

/// Rectangle with 1-art-pixel notched corners: the pixel-art "rounded rect".
nonisolated struct PixelNotchShape: Shape {
    var notch: CGFloat = AIRPGTheme.Shape.notch

    func path(in rect: CGRect) -> Path {
        let n = notch
        var p = Path()
        p.move(to: CGPoint(x: rect.minX + n, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX - n, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX - n, y: rect.minY + n))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + n))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - n))
        p.addLine(to: CGPoint(x: rect.maxX - n, y: rect.maxY - n))
        p.addLine(to: CGPoint(x: rect.maxX - n, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX + n, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX + n, y: rect.maxY - n))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - n))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + n))
        p.addLine(to: CGPoint(x: rect.minX + n, y: rect.minY + n))
        p.closeSubpath()
        return p
    }
}

/// Panel background: ink border, flat fill, 2-art-pixel shade at the bottom.
struct PixelPanelBackground: View {
    var fill: Color = AIRPGTheme.Colors.surface
    var shade: Color = AIRPGTheme.Colors.surfaceShade
    var border: Color = AIRPGTheme.Colors.outline
    var highlight: Color? = nil

    var body: some View {
        let b = AIRPGTheme.Shape.border
        ZStack {
            PixelNotchShape().fill(border)
            VStack(spacing: 0) {
                if let highlight { highlight.frame(height: b) }
                fill
                shade.frame(height: AIRPGTheme.Shape.depth)
            }
            .padding(b)
        }
    }
}

extension View {
    /// Wrap content in a pixel panel (dialogue boxes, cards).
    func pixelPanel(fill: Color = AIRPGTheme.Colors.surface,
                    shade: Color = AIRPGTheme.Colors.surfaceShade,
                    padding: CGFloat = AIRPGTheme.Spacing.m) -> some View {
        self
            .padding(padding)
            .padding(.bottom, AIRPGTheme.Shape.depth)
            .background(PixelPanelBackground(fill: fill, shade: shade))
    }
}

/// Chunky pixel button. Pressed state drops 2 art pixels and loses its shade.
/// Use with a PixelText label, e.g. `Button { } label: { PixelText("Train") }`.
struct PixelButtonStyle: ButtonStyle {
    enum Kind { case primary, secondary }
    var kind: Kind = .primary
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.dynamicTypeSize) private var typeSize

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let fill: Color
        let shade: Color
        let highlight: Color?
        if !isEnabled {
            fill = AIRPGTheme.Colors.disabled; shade = AIRPGTheme.Colors.disabled; highlight = nil
        } else if kind == .primary {
            fill = pressed ? AIRPGTheme.Colors.primaryShade : AIRPGTheme.Colors.primary
            shade = AIRPGTheme.Colors.primaryShade
            highlight = pressed ? nil : AIRPGTheme.Colors.primaryHighlight
        } else {
            fill = pressed ? AIRPGTheme.Colors.secondaryShade : AIRPGTheme.Colors.secondary
            shade = AIRPGTheme.Colors.secondaryShade
            highlight = nil
        }
        return configuration.label
            .frame(maxWidth: .infinity, minHeight: AIRPGTheme.Layout.buttonHeight - AIRPGTheme.Shape.depth)
            .padding(.horizontal, typeSize.isAccessibilitySize ? AIRPGTheme.Spacing.xs : AIRPGTheme.Spacing.m)
            .padding(.bottom, pressed ? 0 : AIRPGTheme.Shape.depth)
            .background(PixelPanelBackground(fill: fill, shade: pressed ? fill : shade,
                                             border: isEnabled ? AIRPGTheme.Colors.outline : AIRPGTheme.Colors.disabledText,
                                             highlight: highlight))
            .opacity(isEnabled ? 1 : 0.9)
            .offset(y: pressed ? AIRPGTheme.Shape.depth : 0)
            .padding(.bottom, pressed ? AIRPGTheme.Shape.depth : 0)
            .contentShape(Rectangle())
            .animation(.linear(duration: AIRPGTheme.Motion.tap), value: pressed)
    }
}

/// Segmented "oops meter" (loss). Value 0...1. Shows the number too: never colour alone.
struct OopsMeter: View {
    var value: Double
    var segments: Int = 10
    @Environment(\.dynamicTypeSize) private var typeSize

    private var bar: some View {
        let filled = Int((value.clamped01 * Double(segments)).rounded(.up))
        return HStack(spacing: AIRPGTheme.PixelScale.unit) {
            ForEach(0..<segments, id: \.self) { i in
                Rectangle()
                    .fill(i < filled ? AIRPGTheme.Colors.oops : AIRPGTheme.Colors.oopsEmpty)
                    .frame(height: 24)
            }
        }
        .padding(AIRPGTheme.Spacing.xxs * 2)
        .background(PixelPanelBackground(fill: AIRPGTheme.Colors.surface, shade: AIRPGTheme.Colors.surface))
    }

    var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                // Spec 016: title row (room for the "?" key), full-width meter, then the percent on its own line.
                VStack(alignment: .leading, spacing: AIRPGTheme.Spacing.xs) {
                    PixelText("Oops", pixelSize: 3)
                        .frame(minHeight: AIRPGTheme.Layout.minTap, alignment: .leading)
                    bar
                    Text("\(Int((value.clamped01 * 100).rounded()))%")
                        .font(AIRPGTheme.Typography.number)
                        .foregroundStyle(AIRPGTheme.Colors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                HStack(spacing: AIRPGTheme.Spacing.xs) {
                    PixelText("Oops", pixelSize: 3)
                    bar
                    Text("\(Int((value.clamped01 * 100).rounded()))%")
                        .font(AIRPGTheme.Typography.number)
                        .foregroundStyle(AIRPGTheme.Colors.textPrimary)
                        .frame(minWidth: 52, alignment: .trailing)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Oops meter")
        .accessibilityValue("\(Int((value.clamped01 * 100).rounded())) percent")
    }
}

private extension Double {
    var clamped01: Double { Swift.min(1, Swift.max(0, self)) }
}

#Preview("Components") {
    VStack(spacing: AIRPGTheme.Spacing.l) {
        Button {} label: { PixelText("Train") }.buttonStyle(PixelButtonStyle())
        Button {} label: { PixelText("Back") }.buttonStyle(PixelButtonStyle(kind: .secondary))
        Button {} label: { PixelText("Test") }.buttonStyle(PixelButtonStyle()).disabled(true)
        HStack(alignment: .top, spacing: AIRPGTheme.Spacing.m) {
            PixelSpriteView(sprite: PixelArt.pipThinking, pixelSize: AIRPGTheme.PixelScale.sprite)
            Text("Best apple, or not?")
                .font(AIRPGTheme.Typography.body)
                .foregroundStyle(AIRPGTheme.Colors.textPrimary)
        }
        .pixelPanel()
        OopsMeter(value: 0.7)
        OopsMeter(value: 0.15)
    }
    .padding(AIRPGTheme.Spacing.screen)
    .background(AIRPGTheme.Colors.background)
}
