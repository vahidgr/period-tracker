import Foundation

/// Colours for the red sun scene as sRGB values, for the day and night scenes.
///
/// Every light colour stays at or below `luminanceCap`. Light blended over the palette gradient then never lifts
/// the background above that cap, so white text keeps 4.5:1 contrast wherever the light falls, including behind
/// the hero text.
struct RedSunLight: Equatable, Sendable {
    struct RGB: Equatable, Sendable {
        let red: Double
        let green: Double
        let blue: Double

        init(red: Double, green: Double, blue: Double) {
            self.red = red
            self.green = green
            self.blue = blue
        }

        /// sRGB hex, e.g. 0xCC380F.
        init(hex: UInt32) {
            self.init(
                red: Double((hex >> 16) & 0xFF) / 255,
                green: Double((hex >> 8) & 0xFF) / 255,
                blue: Double(hex & 0xFF) / 255
            )
        }

        /// WCAG relative luminance (sRGB, linearised).
        var relativeLuminance: Double {
            0.2126 * RGB.linear(red) + 0.7152 * RGB.linear(green) + 0.0722 * RGB.linear(blue)
        }

        /// Blend from `from` to `to`; `t` is clamped to 0...1.
        static func mix(_ from: RGB, _ to: RGB, _ t: Double) -> RGB {
            let share = RedSunMath.clamped01(t)
            return RGB(
                red: from.red + (to.red - from.red) * share,
                green: from.green + (to.green - from.green) * share,
                blue: from.blue + (to.blue - from.blue) * share
            )
        }

        private static func linear(_ channel: Double) -> Double {
            channel <= 0.04045 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
        }
    }

    /// White text (1.05 / (L + 0.05)) keeps 4.5:1 while L is at most about 0.183. This keeps a small margin.
    static let luminanceCap = 0.18

    let discCore: RGB
    let discLimb: RGB
    let corona: RGB
    let haloWarm: RGB
    let haloRed: RGB
    let haloDeep: RGB
    let rim: RGB
    let rays: RGB
    let sandDark: RGB
    let sandOchre: RGB
    let sandTan: RGB
    let cloudBody: RGB
    let cloudSheen: RGB

    /// Colours that carry light, which count against the luminance cap.
    var lightColours: [RGB] {
        [discCore, discLimb, corona, haloWarm, haloRed, haloDeep, rim, rays, sandDark, sandOchre, sandTan, cloudSheen]
    }

    static let day = RedSunLight(
        discCore: RGB(hex: 0xCC380F),
        discLimb: RGB(hex: 0x6E1D0C),
        corona: RGB(hex: 0xB8421A),
        haloWarm: RGB(hex: 0xBA4A24),
        haloRed: RGB(hex: 0xA93422),
        haloDeep: RGB(hex: 0x6E1A22),
        rim: RGB(hex: 0xBE5229),
        rays: RGB(hex: 0xB35A2C),
        sandDark: RGB(hex: 0x7E4426),
        sandOchre: RGB(hex: 0xA6602E),
        sandTan: RGB(hex: 0x94583A),
        cloudBody: RGB(hex: 0x2B0C19),
        cloudSheen: RGB(hex: 0x6A2A3E)
    )

    /// Blood-moon version: the same layout, with darker and fainter light.
    static let night = RedSunLight(
        discCore: RGB(hex: 0x7A1A12),
        discLimb: RGB(hex: 0x3A0A08),
        corona: RGB(hex: 0x5E1A16),
        haloWarm: RGB(hex: 0x6E2A22),
        haloRed: RGB(hex: 0x551A1E),
        haloDeep: RGB(hex: 0x2E0A12),
        rim: RGB(hex: 0x6E2A20),
        rays: RGB(hex: 0x3A1A12),
        sandDark: RGB(hex: 0x4A2A22),
        sandOchre: RGB(hex: 0x5E3A22),
        sandTan: RGB(hex: 0x54362A),
        cloudBody: RGB(hex: 0x12040A),
        cloudSheen: RGB(hex: 0x2A0E18)
    )

    static func forNight(_ isNight: Bool) -> RedSunLight {
        isNight ? night : day
    }
}
