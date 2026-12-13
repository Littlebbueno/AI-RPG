import SwiftUI

/// Drives a `LearningFrame` for one stage: loops while the line is on screen, a still final frame with
/// Reduce Motion. Give it `.id(stage)` so every stage starts its loop at 0.
struct LearningClock<Content: View>: View {
    let stage: LearningStage
    @ViewBuilder var content: (LearningFrame) -> Content

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date()

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            content(LearningFrame.at(context.date.timeIntervalSince(start), stage: stage, reduceMotion: reduceMotion))
        }
    }
}

/// The two rows under the legend while a learning line shows (spec 019): the answer gauge (me / you / the gap)
/// and the step marker (four numbered badges and the loop back to 1). One accessibility container,
/// `train.learningStage`, whose value is the stage name.
struct LearningRows: View {
    let stage: LearningStage
    let frame: LearningFrame
    let demo: LearningDemo
    /// What the brain draws now: the answer of "me" comes from here.
    let shown: LearningDemo.Shown
    /// 1 on phones, `Focus.padFactor` on iPad.
    var scale: CGFloat = 1
    @Environment(\.dynamicTypeSize) private var typeSize

    private typealias Metrics = AIRPGTheme.Learning
    private var unit: CGFloat { AIRPGTheme.PixelScale.unit * scale }

    static func height(scale: CGFloat) -> CGFloat {
        (AIRPGTheme.Learning.gaugeHeight + AIRPGTheme.Learning.stripHeight) * scale
    }

    private var stageIndex: Int { LearningStage.allCases.firstIndex(of: stage) ?? 0 }

    var body: some View {
        VStack(spacing: 0) {
            gauge
                .frame(height: Metrics.gaugeHeight * scale)
            strip
                .frame(height: Metrics.stripHeight * scale)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Learning step")
        .accessibilityValue(stage.rawValue)
        .accessibilityIdentifier("train.learningStage")
    }

    // MARK: Gauge

    private var gauge: some View {
        GeometryReader { proxy in
            let w = proxy.size.width
            let trackX0 = (w * 0.2).rounded(), trackX1 = (w * 0.76).rounded()
            let trackTop = 44 * scale
            let trackH = Metrics.trackHeight * scale
            let trackMid = trackTop + trackH / 2
            let me = shown.output.clamped(0, 1)
            let meX = trackX0 + (trackX1 - trackX0) * CGFloat(me)
            let you = demo.yourAnswer >= 0.5
            let youX = you ? trackX1 : trackX0
            let showYou = stage != .guess
            let showMe = frame.meVisible
            let markerW = Metrics.meMarker.width * scale, markerH = Metrics.meMarker.height * scale
            // Gap between me and you, as a coral checker with a solid row above and below.
            let gapStart = you ? meX + markerW / 2 : youX + Metrics.flagPole.width * scale
            let gapEnd = you ? youX - Metrics.flagPole.width * scale : meX - markerW / 2
            let gapFull = max(0, gapEnd - gapStart)
            let gapLength = gapFull * CGFloat(frame.gapFill)
            let gapRect = CGRect(x: you ? gapStart : gapEnd - gapLength, y: trackTop - Metrics.gapCell * scale * 2,
                                 width: gapLength, height: Metrics.gapCell * scale * 5)
            let meText = "me \(BrainReadout.percent(me))%"
            // "oops" sits under the gap centre; it slides away from "me NN%" until 8 pt clear, and stays inside
            // the gap. It is hidden only when the gap is narrower than the word.
            let textSize = BrainTextMetrics.captionSize(typeSize)
            let oopsW = BrainTextMetrics.width("oops", size: textSize) + 2
            let meW = min(64 * scale, BrainTextMetrics.width(meText, size: textSize) + 2)
            let meLabelX = min(max(meX, 64 * scale / 2 + unit), w - 64 * scale / 2 - unit)
            let oopsCentre: CGFloat? = {
                guard stage == .check, showMe, showYou, !frame.gapHidden, gapRect.width >= oopsW else { return nil }
                var left = gapRect.midX - oopsW / 2
                if you {
                    left = max(left, meLabelX + meW / 2 + 8)
                } else {
                    left = min(left, meLabelX - meW / 2 - 8 - oopsW)
                }
                guard left >= gapRect.minX, left + oopsW <= gapRect.maxX else { return nil }
                return left + oopsW / 2
            }()

            ZStack(alignment: .topLeading) {
                Canvas(rendersAsynchronously: false) { context, _ in
                    // Track and its two end ticks.
                    context.fill(Path(CGRect(x: trackX0, y: trackTop, width: trackX1 - trackX0, height: trackH)),
                                 with: .color(AIRPGTheme.Palette.dusk))
                    for x in [trackX0, trackX1 - unit] {
                        context.fill(Path(CGRect(x: x, y: trackTop - unit, width: unit, height: trackH + unit * 2)),
                                     with: .color(AIRPGTheme.Palette.lavender))
                    }
                    if showYou && showMe && gapLength > 0 && !frame.gapHidden {
                        drawGap(context, rect: gapRect)
                    }
                    if showYou { drawFlag(context, x: youX, trackTop: trackTop, best: you) }
                    if showMe {
                        let rect = CGRect(x: meX - markerW / 2, y: trackMid - markerH / 2, width: markerW, height: markerH)
                        context.fill(Path(rect), with: .color(AIRPGTheme.Palette.ink))
                        context.fill(Path(rect.insetBy(dx: unit, dy: unit)), with: .color(AIRPGTheme.Palette.glow))
                        context.fill(Path(CGRect(x: meX - unit / 2, y: trackMid - unit / 2, width: unit, height: unit)),
                                     with: .color(AIRPGTheme.Palette.glowLight))
                    }
                }

                caption("not best", color: AIRPGTheme.Palette.lavender)
                    .frame(width: trackX0 - unit * 2, alignment: .trailing)
                    .position(x: (trackX0 - unit * 2) / 2, y: trackMid)
                caption("best", color: AIRPGTheme.Palette.lavender)
                    .frame(width: max(0, w - trackX1 - unit * 2), alignment: .leading)
                    .position(x: trackX1 + unit * 2 + max(0, w - trackX1 - unit * 2) / 2, y: trackMid)
                if showYou {
                    caption("you", color: AIRPGTheme.Palette.tealLight)
                        .position(x: you ? youX - Metrics.flagPennant.width * scale - 20 * scale : youX + Metrics.flagPennant.width * scale + 20 * scale,
                                  y: trackTop - Metrics.flagPole.height * scale + Metrics.flagPennant.height * scale / 2)
                }
                if showMe {
                    caption(meText, color: AIRPGTheme.Palette.glowLight)
                        .frame(width: 64 * scale)
                        .position(x: meLabelX, y: trackMid + markerH / 2 + 12 * scale)
                }
                if let oopsCentre {
                    caption("oops", color: AIRPGTheme.Palette.coral)
                        .frame(width: oopsW)
                        .position(x: oopsCentre, y: trackMid + markerH / 2 + 12 * scale)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Pip answers \(BrainReadout.percent(shown.output))% best. You said \(demo.yourAnswer >= 0.5 ? "best" : "not best").")
        .accessibilityIdentifier("train.learningGauge")
    }

    private func caption(_ text: String, color: Color) -> some View {
        Text(text)
            .font(AIRPGTheme.Typography.caption)
            .foregroundStyle(color)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .fixedSize(horizontal: false, vertical: true)
            .multilineTextAlignment(.center)
    }

    private func drawGap(_ context: GraphicsContext, rect: CGRect) {
        let cell = Metrics.gapCell * scale
        let coral = AIRPGTheme.Palette.coral
        // A solid row above and below, a checker of 3 rows between.
        context.fill(Path(CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: cell)), with: .color(coral))
        context.fill(Path(CGRect(x: rect.minX, y: rect.maxY - cell, width: rect.width, height: cell)), with: .color(coral))
        let cols = Int((rect.width / cell).rounded(.up))
        for row in 0..<3 {
            for col in 0..<cols where (col + row) % 2 == 0 {
                let r = CGRect(x: rect.minX + CGFloat(col) * cell, y: rect.minY + cell + CGFloat(row) * cell,
                               width: cell, height: cell).intersection(rect)
                if !r.isNull { context.fill(Path(r), with: .color(coral)) }
            }
        }
    }

    /// Cream pole with a pennant: tealLight at 100% (best), coral at 0% (not best).
    private func drawFlag(_ context: GraphicsContext, x: CGFloat, trackTop: CGFloat, best: Bool) {
        let pole = Metrics.flagPole, pennant = Metrics.flagPennant
        let poleRect = CGRect(x: best ? x - pole.width * scale : x, y: trackTop - pole.height * scale,
                              width: pole.width * scale, height: pole.height * scale)
        context.fill(Path(poleRect), with: .color(AIRPGTheme.Palette.cream))
        let color = best ? AIRPGTheme.Palette.tealLight : AIRPGTheme.Palette.coral
        let px = best ? poleRect.minX - pennant.width * scale : poleRect.maxX
        context.fill(Path(CGRect(x: px, y: poleRect.minY, width: pennant.width * scale, height: pennant.height * scale)),
                     with: .color(color))
    }

    // MARK: Step marker

    private var strip: some View {
        GeometryReader { proxy in
            let badge = Metrics.badge * scale, gap = Metrics.badgeGap * scale
            let x0 = 20 * scale, top = 4 * scale
            let headlineX = x0 + badge * 4 + gap * 3 + gap
            let loopOn = stage == .repeatStage
            let lit = frameBadge
            ZStack(alignment: .topLeading) {
                Canvas(rendersAsynchronously: false) { context, _ in
                    let line = Metrics.loopLine * scale
                    let color = loopOn ? AIRPGTheme.Palette.glow : AIRPGTheme.Palette.dusk
                    let cx1 = x0 + badge / 2, cx4 = x0 + 3 * (badge + gap) + badge / 2
                    let bottom = top + badge
                    context.fill(Path(CGRect(x: cx4 - line / 2, y: bottom, width: line, height: gap)), with: .color(color))
                    context.fill(Path(CGRect(x: cx1 - line / 2, y: bottom + gap - line, width: cx4 - cx1 + line, height: line)),
                                 with: .color(color))
                    context.fill(Path(CGRect(x: cx1 - line / 2, y: bottom, width: line, height: gap)), with: .color(color))
                    // Arrowhead into badge 1.
                    for dx in [-line, line] {
                        context.fill(Path(CGRect(x: cx1 + dx - line / 2, y: bottom + line, width: line, height: line)),
                                     with: .color(color))
                    }
                    // Dotted lavender line between the badges.
                    for k in 0..<3 {
                        let gx = x0 + CGFloat(k) * (badge + gap) + badge
                        for d in [0, 2] {
                            context.fill(Path(CGRect(x: gx + CGFloat(d) * line, y: top + badge / 2 - line / 2, width: line, height: line)),
                                         with: .color(AIRPGTheme.Palette.lavender))
                        }
                    }
                }
                ForEach(0..<4, id: \.self) { k in
                    let active = lit.contains(k)
                    stepBadge(k, active: active)
                        .position(x: x0 + CGFloat(k) * (badge + gap) + badge / 2, y: top + badge / 2)
                }
                if let current = LearningStage.allCases.firstIndex(of: stage) {
                    Brackets(rect: CGRect(x: x0 + CGFloat(current) * (badge + gap) - 2 * unit, y: top - 2 * unit,
                                          width: badge + 4 * unit, height: badge + 4 * unit))
                }
                Text("\(stageIndex + 1) · \(stage.rawValue.capitalized)")
                    .font(AIRPGTheme.Typography.headline)
                    .foregroundStyle(AIRPGTheme.Palette.glowLight)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .frame(width: max(0, proxy.size.width - headlineX - 8 * scale), alignment: .leading)
                    .position(x: headlineX + max(0, proxy.size.width - headlineX - 8 * scale) / 2, y: top + badge / 2)
                    .accessibilityHidden(true)
            }
        }
    }

    /// Badges drawn lit: the stage's own badge (always), plus the lap badge while repeating.
    private var frameBadge: Set<Int> {
        var set: Set<Int> = [stageIndex]
        if stage == .repeatStage { set.insert(frame.badge) }
        return set
    }

    private func stepBadge(_ index: Int, active: Bool) -> some View {
        let badge = Metrics.badge * scale
        let name = LearningStage.allCases[index].rawValue
        let isCurrent = index == stageIndex
        return ZStack {
            PixelPanelBackground(fill: active ? AIRPGTheme.Palette.glow : AIRPGTheme.Palette.dusk,
                                 shade: active ? AIRPGTheme.Palette.appleOrange : AIRPGTheme.Palette.dusk,
                                 border: active ? AIRPGTheme.Palette.ink : AIRPGTheme.Palette.lavender)
            PixelText("\(index + 1)", color: active ? AIRPGTheme.Palette.ink : AIRPGTheme.Palette.lavender,
                      pixelSize: 4 * scale, scalesWithType: false)
                .accessibilityHidden(true)
        }
        .frame(width: badge, height: badge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Step \(index + 1), \(name)")
        .accessibilityValue(isCurrent ? "active" : "inactive")
        .accessibilityIdentifier("train.learningStep.\(name)")
    }
}

private extension Double {
    func clamped(_ lower: Double, _ upper: Double) -> Double { Swift.min(Swift.max(self, lower), upper) }
}
