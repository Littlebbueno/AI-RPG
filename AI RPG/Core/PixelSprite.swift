import Foundation

/// An opaque 24-bit colour used by pixel sprites.
nonisolated struct PixelColor: Hashable, Sendable {
    let red: UInt8
    let green: UInt8
    let blue: UInt8

    init(red: UInt8, green: UInt8, blue: UInt8) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    /// 0xRRGGBB, e.g. PixelColor(hex: 0xFF8800) → red 255, green 136, blue 0
    init(hex: UInt32) {
        red = UInt8((hex >> 16) & 0xFF)
        green = UInt8((hex >> 8) & 0xFF)
        blue = UInt8(hex & 0xFF)
    }
}

/// A small pixel-art image described as rows of palette keys.
nonisolated struct PixelSprite: Equatable, Sendable {
    let width: Int
    let height: Int
    /// Row-major pixels; nil is transparent.
    private let pixels: [PixelColor?]

    /// One String per row, top to bottom; one Character per pixel.
    /// "." and " " are transparent; every other character must be a key of `palette`.
    init(rows: [String], palette: [Character: PixelColor]) {
        let width = rows.first?.count ?? 0
        var pixels: [PixelColor?] = []
        pixels.reserveCapacity(width * rows.count)
        for row in rows {
            precondition(row.count == width, "All sprite rows must have the same length")
            for character in row {
                if character == "." || character == " " {
                    pixels.append(nil)
                } else {
                    guard let color = palette[character] else {
                        preconditionFailure("Sprite key '\(character)' is missing from the palette")
                    }
                    pixels.append(color)
                }
            }
        }
        self.width = width
        self.height = rows.count
        self.pixels = pixels
    }

    private init(width: Int, height: Int, pixels: [PixelColor?]) {
        self.width = width
        self.height = height
        self.pixels = pixels
    }

    /// A copy one pixel taller with row `y` drawn twice (used to stretch Wally's legs while idling).
    func repeatingRow(_ y: Int) -> PixelSprite {
        precondition(y >= 0 && y < height, "Row out of bounds")
        let row = Array(pixels[(y * width)..<((y + 1) * width)])
        var copy = pixels
        copy.insert(contentsOf: row, at: y * width)
        return PixelSprite(width: width, height: height + 1, pixels: copy)
    }

    /// nil for transparent pixels. (0, 0) is the top-left pixel.
    func color(x: Int, y: Int) -> PixelColor? {
        guard x >= 0, y >= 0, x < width, y < height else { return nil }
        return pixels[y * width + x]
    }

    /// Distinct non-transparent colours used.
    var colorCount: Int {
        Set(pixels.compactMap { $0 }).count
    }
}
