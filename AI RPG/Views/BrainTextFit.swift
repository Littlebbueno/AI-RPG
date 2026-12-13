import SwiftUI
import UIKit

/// Text sizes for the labelled brain diagram in focus mode (spec 018): column labels and readouts share ONE
/// size; when the words do not fit, that one size shrinks (never "…"), and the in/out columns move to make room.
nonisolated struct BrainTextPlan {
    /// Shared font size of labels and readouts.
    var fontSize: CGFloat
    /// x of the input, hidden and output columns.
    var xIn: CGFloat
    var xHidden: CGFloat
    var xOut: CGFloat
    /// Width of the three column-label chips (text + side padding): inputs, hidden, output.
    var labelWidths: [CGFloat]

    var font: Font { BrainTextMetrics.font(fontSize) }
}

nonisolated enum BrainTextMetrics {
    /// Apple's Caption 1 point size for a Dynamic Type size (the diagram text style).
    static func captionSize(_ size: DynamicTypeSize) -> CGFloat {
        switch size {
        case .xSmall, .small, .medium: 11
        case .large: 12
        case .xLarge: 13
        case .xxLarge: 14
        default: 15
        }
    }

    static func font(_ size: CGFloat) -> Font {
        Font.system(size: size, design: .rounded).weight(.semibold)
    }

    /// Width of one line of text in the rounded font used by the diagram.
    static func width(_ text: String, size: CGFloat, bold: Bool = false) -> CGFloat {
        let base = UIFont.systemFont(ofSize: size, weight: bold ? .bold : .semibold)
        let font = base.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: size) } ?? base
        return ceil((text as NSString).size(withAttributes: [.font: font]).width)
    }

    /// Picks the largest shared size (at most the Dynamic Type size, down to 55%) where all words fit.
    static func plan(width w: CGFloat, scale: CGFloat, half: CGFloat, readoutGap: CGFloat,
                     typeSize: DynamicTypeSize) -> BrainTextPlan {
        let grid = AIRPGTheme.PixelScale.unit * scale
        func snap(_ v: CGFloat) -> CGFloat { (v / grid).rounded() * grid }
        let base = captionSize(typeSize)
        let pad = AIRPGTheme.Spacing.xxs * 2
        var factor: CGFloat = 1
        while true {
            let s = (base * factor * 2).rounded() / 2
            let inWords = max(width("redness", size: s), width("damage", size: s), width("100%", size: s, bold: true)) + 2
            let outWords = max(width("best?", size: s), width("100%", size: s, bold: true)) + 2
            let labels = ["What Pip sees", "Thinking", "Answer"].map { width($0, size: s) + pad }
            let xIn = max(snap(w * 0.26), (( inWords + readoutGap + half + 2) / grid).rounded(.up) * grid)
            let xOut = min(snap(w * 0.78), ((w - (outWords + readoutGap + half + 2)) / grid).rounded(.down) * grid)
            let xHidden = snap((xIn + xOut) / 2)
            let room = 64 * scale
            let fits = xHidden - xIn >= room && xOut - xHidden >= room
                && labels[0] / 2 + labels[1] / 2 + 4 <= xHidden - xIn
                && labels[1] / 2 + labels[2] / 2 + 4 <= xOut - xHidden
                && xIn - labels[0] / 2 >= 0 && xOut + labels[2] / 2 <= w
            if fits || factor <= 0.55 {
                return BrainTextPlan(fontSize: s, xIn: xIn, xHidden: xHidden, xOut: xOut, labelWidths: labels)
            }
            factor -= 0.05
        }
    }
}
