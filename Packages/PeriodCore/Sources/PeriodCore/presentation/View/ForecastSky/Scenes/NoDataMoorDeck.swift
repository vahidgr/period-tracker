/// Stratus deck (day) and broken deck (night), math-A §1.5. Each element is a soft ellipse in a row that drifts
/// slowly to the right at 0.0012H per second, wrapping on a 1.8W period.
enum NoDataMoorDeck {
    struct Element: Equatable, Sendable {
        let isDark: Bool
        let uCentre: Double
        let vCentre: Double
        /// Full width in W.
        let widthW: Double
        /// Full height in H.
        let heightH: Double
    }

    /// Wrap period in W, also the drift period.
    static let periodW = 1.8
    /// Drift speed in H per second.
    static let speedH = 0.0012

    static let elements: [Element] = [
        Element(isDark: false, uCentre: 0.20, vCentre: 0.050, widthW: 1.8, heightH: 0.08),
        Element(isDark: true, uCentre: 0.60, vCentre: 0.085, widthW: 1.6, heightH: 0.05),
        Element(isDark: false, uCentre: 0.85, vCentre: 0.120, widthW: 1.5, heightH: 0.06),
        Element(isDark: true, uCentre: 0.05, vCentre: 0.145, widthW: 1.3, heightH: 0.05),
        Element(isDark: false, uCentre: 0.45, vCentre: 0.170, widthW: 1.2, heightH: 0.05),
    ]

    /// D(t) in points: 1.8W·fract(0.0012H·t/(1.8W)). Nil time is frozen at 0.
    static func offset(time: Double?, frame: NoDataMoorFrame) -> Double {
        guard let t = NoDataMoorMotion.validTime(time), !frame.isEmpty else { return 0 }
        let period = periodW * frame.width
        return period * SunnyMath.fract(speedH * frame.height * t / period)
    }

    /// Horizontal centres in points of the copies of `element` that touch [0, W]. Copies sit at x̂ + 1.8W·k for
    /// k in −1...1, where x̂ = mod(W·u_c + offset, 1.8W).
    static func copyCentres(_ element: Element, frame: NoDataMoorFrame, offset: Double) -> [Double] {
        guard !frame.isEmpty else { return [] }
        let period = periodW * frame.width
        let start = period * SunnyMath.fract((frame.width * element.uCentre + offset) / period)
        let half = element.widthW * frame.width / 2
        return (-1...1).map { start + period * Double($0) }.filter { centre in
            centre + half > 0 && centre - half < frame.width
        }
    }
}
