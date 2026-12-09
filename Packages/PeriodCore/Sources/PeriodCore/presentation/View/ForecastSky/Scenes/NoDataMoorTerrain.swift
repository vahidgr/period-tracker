import Foundation

/// One sine term of a ridge: v contributes −amplitude·sin(2πξ/wavelength + phase).
struct NoDataMoorSineTerm: Equatable, Sendable {
    let amplitude: Double
    let wavelength: Double
    let phase: Double
}

/// A ridge line as unit height v = base − Σ aₖ sin(2πξ/λₖ + φₖ) (math-A §1.1).
struct NoDataMoorRidge: Equatable, Sendable {
    let id: NoDataMoorTerrain.RidgeID
    let base: Double
    let terms: [NoDataMoorSineTerm]

    var amplitudeSum: Double {
        terms.reduce(0) { $0 + $1.amplitude }
    }

    /// Smallest v, the highest point on screen: v_top = base − Σa.
    var topV: Double {
        base - amplitudeSum
    }

    /// Largest v over all ξ: base + Σa. A wisp of the bank behind sits below this.
    var maxCrestV: Double {
        base + amplitudeSum
    }

    /// Gradient end: the fill is constant below v_dark = base + 0.10.
    var darkV: Double {
        base + 0.10
    }
}

/// Ridges, the horizon airlight, the tarn and the tree: all static per size (math-A §1.1, §1.7 to §1.9).
enum NoDataMoorTerrain {
    enum RidgeID: CaseIterable, Sendable {
        case r4
        case r3
        case r2
        case r1
    }

    /// Ridge fill colours Cᵢ at the top of each gradient (math-A §1.1). The 0.88 end is derived.
    static func baseColour(_ id: RidgeID, isNight: Bool) -> NoDataMoorColor {
        switch (id, isNight) {
        case (.r4, false): NoDataMoorColor(hex: 0x565D68)
        case (.r3, false): NoDataMoorColor(hex: 0x484E54)
        case (.r2, false): NoDataMoorColor(hex: 0x3B4141)
        case (.r1, false): NoDataMoorColor(hex: 0x323634)
        case (.r4, true): NoDataMoorColor(hex: 0x25292F)
        case (.r3, true): NoDataMoorColor(hex: 0x1C1F25)
        case (.r2, true): NoDataMoorColor(hex: 0x15171B)
        case (.r1, true): NoDataMoorColor(hex: 0x0F1013)
        }
    }

    static func ridge(_ id: RidgeID) -> NoDataMoorRidge {
        switch id {
        case .r4:
            NoDataMoorRidge(id: id, base: 0.680, terms: [
                term(0.012, 1.10, 0.4), term(0.006, 0.43, 2.0),
            ])
        case .r3:
            NoDataMoorRidge(id: id, base: 0.725, terms: [
                term(0.018, 0.85, 1.7), term(0.007, 0.31, 0.3),
            ])
        case .r2:
            NoDataMoorRidge(id: id, base: 0.790, terms: [
                term(0.026, 0.70, Double.pi / 2), term(0.010, 0.24, 1.2),
            ])
        case .r1:
            NoDataMoorRidge(id: id, base: 0.875, terms: [
                term(0.035, 0.95, 3 * Double.pi / 2), term(0.012, 0.37, 3 * Double.pi / 2),
                term(0.002, 0.051, 0.9), term(0.0015, 0.029, 2.4),
            ])
        }
    }

    /// Back-to-front order: R4, R3, R2, R1.
    static var ridges: [NoDataMoorRidge] {
        RidgeID.allCases.map { ridge($0) }
    }

    /// Ridge crest v at phase coordinate ξ. Non-finite ξ counts as 0.
    static func crest(_ ridge: NoDataMoorRidge, xi: Double) -> Double {
        let x = SunnyMath.finite(xi)
        let sum = ridge.terms.reduce(0) { total, term in
            total + term.amplitude * sin(2 * Double.pi * x / term.wavelength + term.phase)
        }
        return ridge.base - sum
    }

    static func crest(_ id: RidgeID, xi: Double) -> Double {
        crest(ridge(id), xi: xi)
    }

    /// Fill colour at height `v`: Cᵢ·(1 − 0.12·clamp01((v − v_top)/(v_dark − v_top))).
    static func fill(_ id: RidgeID, isNight: Bool, v: Double) -> NoDataMoorColor {
        let r = ridge(id)
        return shaded(baseColour(id, isNight: isNight), topV: r.topV, darkV: r.darkV, v: v)
    }

    /// Shading rule for any base colour: factor 1 − 0.12·clamp01((v − top)/(dark − top)). A span that is not positive
    /// counts as fully dark (factor 0.88), so the result stays finite.
    static func shaded(_ base: NoDataMoorColor, topV: Double, darkV: Double, v: Double) -> NoDataMoorColor {
        let span = darkV - topV
        let t = span > 0 ? SunnyMath.clamp01((v - topV) / span) : 1
        return base.scaled(by: 1 - 0.12 * t)
    }

    /// Horizon airlight (day) or skyglow (night) alpha at height `v`: a_max·clamp01((v − 0.45)/0.23).
    static func hazeAlpha(isNight: Bool, v: Double) -> Double {
        let peak = isNight ? 0.30 : 0.24
        return peak * SunnyMath.clamp01((v - 0.45) / 0.23)
    }

    static func hazeColour(isNight: Bool) -> NoDataMoorColor {
        isNight ? NoDataMoorColor.skyglowNight : NoDataMoorColor.airlightDay
    }

    /// The tarn ellipse in points: centre (0.30W, 0.835H), rx = min(0.13H, 0.22W), ry = 0.0075H.
    struct Tarn: Equatable, Sendable {
        let centre: SunnyPoint
        let rx: Double
        let ry: Double
    }

    static func tarn(frame: NoDataMoorFrame) -> Tarn {
        Tarn(
            centre: SunnyPoint(x: 0.30 * frame.width, y: 0.835 * frame.height),
            rx: min(0.13 * frame.height, 0.22 * frame.width),
            ry: 0.0075 * frame.height
        )
    }

    /// The tree on R2 at u = 0.72, in points. The trunk runs from its bottom to its top; the crown is an ellipse
    /// centred on the trunk top, rotated −10°.
    struct Tree: Equatable, Sendable {
        let trunkBottom: SunnyPoint
        let trunkTop: SunnyPoint
        let crownWidth: Double
        let crownHeight: Double
        let crownDegrees: Double
        /// Unit height of the R2 crest at the base, used for the tree colour.
        let baseV: Double
    }

    static func tree(frame: NoDataMoorFrame) -> Tree {
        let baseV = crest(.r2, xi: frame.xi(u: 0.72))
        let xb = 0.72 * frame.width
        let yb = baseV * frame.height
        let h = frame.height
        return Tree(
            trunkBottom: SunnyPoint(x: xb, y: yb + 0.002 * h),
            trunkTop: SunnyPoint(x: xb + 0.002495 * h, y: yb - 0.011738 * h),
            crownWidth: 0.014 * h,
            crownHeight: 0.008 * h,
            crownDegrees: -10,
            baseV: baseV
        )
    }

    private static func term(_ amplitude: Double, _ wavelength: Double, _ phase: Double) -> NoDataMoorSineTerm {
        NoDataMoorSineTerm(amplitude: amplitude, wavelength: wavelength, phase: phase)
    }
}
