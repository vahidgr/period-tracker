/// An sRGB colour with components in 0...1. Pure arithmetic with no SwiftUI, so the noData colour rules can be
/// unit-tested. Compositing is source-over in sRGB, as the Canvas does (math-A §0).
struct NoDataMoorColor: Equatable, Sendable {
    let red: Double
    let green: Double
    let blue: Double

    init(red: Double, green: Double, blue: Double) {
        self.red = SunnyMath.clamp01(red)
        self.green = SunnyMath.clamp01(green)
        self.blue = SunnyMath.clamp01(blue)
    }

    /// sRGB hex, e.g. 0x656D7D.
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }

    /// Each channel multiplied by `factor`, as the design's darkening stops are defined.
    func scaled(by factor: Double) -> NoDataMoorColor {
        NoDataMoorColor(red: red * factor, green: green * factor, blue: blue * factor)
    }

    /// Linear interpolation in sRGB. `fraction` is clamped to 0...1.
    func mixed(with other: NoDataMoorColor, fraction: Double) -> NoDataMoorColor {
        let t = SunnyMath.clamp01(fraction)
        return NoDataMoorColor(
            red: red + t * (other.red - red),
            green: green + t * (other.green - green),
            blue: blue + t * (other.blue - blue)
        )
    }

    /// Source-over: this colour is the backdrop and `foreground` lies over it at `alpha`, giving C + a(F − C).
    func covered(by foreground: NoDataMoorColor, alpha: Double) -> NoDataMoorColor {
        mixed(with: foreground, fraction: alpha)
    }

    /// WCAG relative luminance.
    var luminance: Double {
        SunnyLegibility.luminance(red: red, green: green, blue: blue)
    }

    /// Channels rounded to 0...255, for comparison with design hex values.
    var bytes: [Int] {
        [red, green, blue].map { Int(($0 * 255).rounded()) }
    }

    /// Koschmieder haze: an object seen through haze of transmittance `transmittance` appears as I·T + S·(1 − T).
    static func haze(object: NoDataMoorColor, airlight: NoDataMoorColor, transmittance: Double) -> NoDataMoorColor {
        let t = SunnyMath.clamp01(transmittance)
        return NoDataMoorColor(
            red: object.red * t + airlight.red * (1 - t),
            green: object.green * t + airlight.green * (1 - t),
            blue: object.blue * t + airlight.blue * (1 - t)
        )
    }

    /// The palette gradient behind the scene at unit height `v`, interpolated in sRGB. Same stops as `ForecastSky`.
    static func skyGradient(isNight: Bool, v: Double) -> NoDataMoorColor {
        let top = isNight ? skyNightTop : skyDayTop
        let bottom = isNight ? skyNightBottom : skyDayBottom
        return top.mixed(with: bottom, fraction: v)
    }

    static let skyDayTop = NoDataMoorColor(hex: 0x3B4250)
    static let skyDayBottom = NoDataMoorColor(hex: 0x5A6272)
    static let skyNightTop = NoDataMoorColor(hex: 0x15181F)
    static let skyNightBottom = NoDataMoorColor(hex: 0x2B303B)
    /// Horizon airlight (day) and skyglow (night), math-A §1.7.
    static let airlightDay = NoDataMoorColor(hex: 0x9AA2B0)
    static let skyglowNight = NoDataMoorColor(hex: 0x3A4150)
    /// Stars, and the day stratus light deck.
    static let star = NoDataMoorColor(hex: 0xC9CED8)
    static let deckDarkDay = NoDataMoorColor(hex: 0x2E3440)
    static let deckNight = NoDataMoorColor(hex: 0x0E1015)
    static let tarnDay = NoDataMoorColor(hex: 0x545B68)
    static let tarnNight = NoDataMoorColor(hex: 0x262B34)
    static let rimDay = NoDataMoorColor(hex: 0x6A7282)
    static let rimNight = NoDataMoorColor(hex: 0x2F3540)
    static let catsPaw = NoDataMoorColor(hex: 0x3F4550)
}
