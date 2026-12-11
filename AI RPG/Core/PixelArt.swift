import Foundation

/// The game's sprite library. Art and palette keys come from Design (`design/tokens`),
/// transcribed here as rows so the core stays free of UI frameworks.
nonisolated enum PixelArt {
    /// Design palette keys → colours (same hex values as `AIRPGTheme.Palette`).
    static let palette: [Character: PixelColor] = [
        "K": PixelColor(hex: 0x2B2140), // ink
        "S": PixelColor(hex: 0x3D2E5C), // night
        "P": PixelColor(hex: 0x6B4E9B), // dusk
        "V": PixelColor(hex: 0xB7A6E0), // lavender
        "c": PixelColor(hex: 0xFFF4DF), // cream
        "p": PixelColor(hex: 0xFBE3BE), // paper
        "s": PixelColor(hex: 0xE8C690), // sand
        "T": PixelColor(hex: 0x4FC3C9), // teal
        "t": PixelColor(hex: 0xA8F0EC), // tealLight
        "D": PixelColor(hex: 0x2E8A99), // tealDark
        "Y": PixelColor(hex: 0xFFD45C), // glow
        "y": PixelColor(hex: 0xFFF3B0), // glowLight
        "C": PixelColor(hex: 0xFF8C6B), // coral
        "R": PixelColor(hex: 0xE8505B), // berry
        "r": PixelColor(hex: 0xB03049), // berryShade
        "L": PixelColor(hex: 0x5FBF77), // leaf
        "l": PixelColor(hex: 0x2F7D5B), // leafDark
        "u": PixelColor(hex: 0xB5DB6A), // unripe
        "B": PixelColor(hex: 0x8A5A3C), // rotten
        "b": PixelColor(hex: 0x5C3A2A), // rottenDark
        "M": PixelColor(hex: 0xC9C46A), // mold
        "G": PixelColor(hex: 0xB9B3C9), // stone
        "w": PixelColor(hex: 0xFFFFFF), // white
    ]

    /// Pip idle, frame 1.
    static let pip = PixelSprite(rows: [
        "......KKKK......",
        ".....KyyYYK.....",
        ".....KYYYYK.....",
        "......KKKK......",
        ".......KK.......",
        "..KKKKKKKKKKKK..",
        ".KttttttttttttK.",
        ".KtKKKKKKKKKKDK.",
        ".KtKSSSSSSSSKDK.",
        ".KtKSySSSSySKDK.",
        ".KtKSySSSSySKDK.",
        ".KCKSSSyySSSKCK.",
        ".KtKKKKKKKKKKDK.",
        ".KDDDDDDDDDDDDK.",
        "..KKKKKKKKKKKK..",
        "...KKKKKKKKKK...",
        ".KTKTTtYYtTTKTK.",
        "..KKTTTTTTTDKK..",
        "...KKKKKKKKKK...",
        "....KGK..KGK....",
        "....KKK..KKK....",
    ], palette: palette)

    /// Pip idle, frame 2: eyes closed (thin lines), same size as `pip`.
    static let pipBlink = PixelSprite(rows: [
        "......KKKK......",
        ".....KyyYYK.....",
        ".....KYYYYK.....",
        "......KKKK......",
        ".......KK.......",
        "..KKKKKKKKKKKK..",
        ".KttttttttttttK.",
        ".KtKKKKKKKKKKDK.",
        ".KtKSSSSSSSSKDK.",
        ".KtKSSSSSSSSKDK.",
        ".KtKyySSSSyyKDK.",
        ".KCKSSSyySSSKCK.",
        ".KtKKKKKKKKKKDK.",
        ".KDDDDDDDDDDDDK.",
        "..KKKKKKKKKKKK..",
        "...KKKKKKKKKK...",
        ".KTKTTtYYtTTKTK.",
        "..KKTTTTTTTDKK..",
        "...KKKKKKKKKK...",
        "....KGK..KGK....",
        "....KKK..KKK....",
    ], palette: palette)
}
