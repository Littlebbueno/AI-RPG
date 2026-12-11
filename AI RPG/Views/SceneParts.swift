import SwiftUI

/// A row of 4 pt checker squares that dithers from one flat band colour into the next.
struct DitherRow: View {
    var top: Color
    var bottom: Color
    private let cell = AIRPGTheme.PixelScale.unit

    var body: some View {
        Canvas(rendersAsynchronously: false) { context, size in
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(bottom))
            let columns = Int((size.width / cell).rounded(.up))
            for column in 0..<columns {
                // Two rows: top row mostly `top`, bottom row sparse `top`.
                context.fill(Path(CGRect(x: CGFloat(column) * cell, y: 0, width: cell, height: cell)),
                             with: .color(column.isMultiple(of: 2) ? top : bottom))
                if column % 4 == 1 {
                    context.fill(Path(CGRect(x: CGFloat(column) * cell, y: cell, width: cell, height: cell)),
                                 with: .color(top))
                }
            }
        }
        .frame(height: cell * 2)
        .accessibilityHidden(true)
    }
}

/// Flat dusk sky with a few stars and glow pixels, dithered into lavender.
struct SkyBackdrop: View {
    /// Fraction of the height painted dusk before the lavender band.
    var duskFraction: CGFloat = 0.16
    /// Draw stars here. Turn off when the caller places a `StarField` inside the safe area.
    var showStars = true

    var body: some View {
        GeometryReader { proxy in
            let duskHeight = (proxy.size.height * duskFraction / AIRPGTheme.PixelScale.unit).rounded() * AIRPGTheme.PixelScale.unit
            VStack(spacing: 0) {
                AIRPGTheme.Colors.skyTop.frame(height: duskHeight)
                DitherRow(top: AIRPGTheme.Colors.skyTop, bottom: AIRPGTheme.Colors.skyMiddle)
                AIRPGTheme.Colors.skyMiddle
            }
            .overlay(alignment: .topLeading) {
                if showStars { StarField(size: proxy.size) }
            }
        }
        .accessibilityHidden(true)
    }
}

/// Decorative stars at fixed relative positions (no randomness, stable between frames).
struct StarField: View {
    let size: CGSize
    private let stars: [(CGFloat, CGFloat)] = [(0.1, 0.04), (0.86, 0.06), (0.08, 0.26), (0.9, 0.22), (0.82, 0.44)]
    private let glints: [(CGFloat, CGFloat)] = [(0.3, 0.03), (0.75, 0.02), (0.95, 0.13), (0.06, 0.12), (0.12, 0.4), (0.88, 0.31)]

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(stars.indices, id: \.self) { i in
                PixelSpriteView(sprite: PixelArt.star, pixelSize: AIRPGTheme.PixelScale.unit)
                    .offset(x: snap(stars[i].0 * size.width), y: snap(stars[i].1 * size.height))
            }
            ForEach(glints.indices, id: \.self) { i in
                Rectangle()
                    .fill(AIRPGTheme.Palette.glowLight)
                    .frame(width: AIRPGTheme.PixelScale.unit, height: AIRPGTheme.PixelScale.unit)
                    .offset(x: snap(glints[i].0 * size.width), y: snap(glints[i].1 * size.height))
            }
        }
    }

    private func snap(_ value: CGFloat) -> CGFloat {
        (value / AIRPGTheme.PixelScale.unit).rounded() * AIRPGTheme.PixelScale.unit
    }
}

/// Grass lip (leaf + leafDark checker) on top of sandy soil with paper speckles.
struct GroundStrip: View {
    private let cell = AIRPGTheme.PixelScale.unit

    var body: some View {
        VStack(spacing: 0) {
            Canvas(rendersAsynchronously: false) { context, size in
                context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(AIRPGTheme.Colors.grass))
                let columns = Int((size.width / cell).rounded(.up))
                for column in 0..<columns where column.isMultiple(of: 2) {
                    context.fill(Path(CGRect(x: CGFloat(column) * cell, y: 0, width: cell, height: cell)),
                                 with: .color(AIRPGTheme.Palette.leafDark))
                }
                for column in 0..<columns where column % 3 == 0 {
                    context.fill(Path(CGRect(x: CGFloat(column) * cell, y: cell * 2, width: cell, height: cell)),
                                 with: .color(AIRPGTheme.Palette.leafDark))
                }
            }
            .frame(height: cell * 3)
            Canvas(rendersAsynchronously: false) { context, size in
                context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(AIRPGTheme.Colors.ground))
                let step = cell * 8
                var row = 0
                var y = cell * 3
                while y < size.height {
                    var x = (row.isMultiple(of: 2) ? cell * 2 : cell * 6)
                    while x < size.width {
                        context.fill(Path(CGRect(x: x, y: y, width: cell, height: cell)),
                                     with: .color(AIRPGTheme.Palette.paper))
                        x += step
                    }
                    y += cell * 6
                    row += 1
                }
            }
        }
        .accessibilityHidden(true)
    }
}

/// A tiny 2-3-1 network drawn with neuron sprites: solid lines for positive, dashed for negative.
struct MiniNetworkDecoration: View {
    var neuronScale: CGFloat = AIRPGTheme.Network.neuronScale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulseOn = true

    private let columns: [[CGFloat]] = [[0.3, 0.7], [0.12, 0.5, 0.88], [0.5]]
    /// (from column, from index, to index, positive)
    private let links: [(Int, Int, Int, Bool)] = [
        (0, 0, 0, true), (0, 0, 1, false), (0, 0, 2, true),
        (0, 1, 0, true), (0, 1, 1, false), (0, 1, 2, false),
        (1, 0, 0, true), (1, 1, 0, false), (1, 2, 0, true),
    ]

    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width, h = proxy.size.height
            let xs: [CGFloat] = [0.08, 0.5, 0.92].map { $0 * w }
            let point = { (column: Int, index: Int) in CGPoint(x: xs[column], y: columns[column][index] * h) }
            ZStack {
                Canvas(rendersAsynchronously: false) { context, _ in
                    for link in links {
                        var path = Path()
                        path.move(to: point(link.0, link.1))
                        path.addLine(to: point(link.0 + 1, link.2))
                        let style = link.3
                            ? StrokeStyle(lineWidth: AIRPGTheme.PixelScale.unit)
                            : StrokeStyle(lineWidth: AIRPGTheme.PixelScale.unit, dash: AIRPGTheme.Network.negativeDash)
                        context.stroke(path, with: .color(link.3 ? AIRPGTheme.Colors.weightPositive : AIRPGTheme.Colors.weightNegative),
                                       style: style)
                    }
                }
                ForEach(0..<columns.count, id: \.self) { column in
                    ForEach(0..<columns[column].count, id: \.self) { index in
                        let isOff = column == 1 && index == 1
                        PixelSpriteView(sprite: isOff || (!pulseOn && column == 2) ? PixelArt.neuronOff : PixelArt.neuronOn,
                                        pixelSize: neuronScale)
                            .position(point(column, index))
                    }
                }
            }
        }
        .task(id: reduceMotion) {
            pulseOn = true
            guard !reduceMotion else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(AIRPGTheme.Motion.pulse))
                pulseOn.toggle()
            }
        }
        .accessibilityHidden(true)
    }
}
