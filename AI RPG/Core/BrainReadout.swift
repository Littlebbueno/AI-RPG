import Foundation

/// How a neuron's value is shown in the brain diagram: five brightness steps and written numbers (spec 010).
nonisolated enum BrainReadout {
    /// Number of brightness steps a neuron can have.
    static let levelCount = 5

    /// Brightness step of a neuron: 0 (dark) ... 4 (brightest). The value is clamped to 0...1.
    ///  [0, 0.15) -> 0   [0.15, 0.35) -> 1   [0.35, 0.55) -> 2   [0.55, 0.8) -> 3   [0.8, 1] -> 4
    static func level(for activation: Double) -> Int {
        let v = clamp(activation)
        if v < 0.15 { return 0 }
        if v < 0.35 { return 1 }
        if v < 0.55 { return 2 }
        if v < 0.8 { return 3 }
        return 4
    }

    /// 0...100, `(clamped value * 100).rounded()`.
    static func percent(_ value: Double) -> Int {
        Int((clamp(value) * 100).rounded())
    }

    /// "redness 50%", "damage 70%", "ripe? 12%".
    static func inputText(name: String, value: Double) -> String {
        "\(name) \(percent(value))%"
    }

    private static func clamp(_ value: Double) -> Double {
        guard value.isFinite else { return 0 }
        return min(max(value, 0), 1)
    }
}
