import Foundation

/// Fog banks F3, F2, F1, their wisps, and the ground wisps F0 (math-A §1.2 to §1.6). Everything here is a pure
/// function of the frame, the time and the seeds. A nil time is the frozen frame: every drift is 0 and every
/// breathing factor is 1.
enum NoDataMoorFog {
    enum Bank: CaseIterable, Sendable {
        case f3
        case f2
        case f1
    }

    /// Bank geometry: top τ, edge depth δ, peak alpha ᾱ (day and night), speed σ (H/s), breathing period P (s), colours.
    struct Spec: Equatable, Sendable {
        let top: Double
        let depth: Double
        let dayPeak: Double
        let nightPeak: Double
        let speed: Double
        let period: Double
        let dayColour: NoDataMoorColor
        let nightColour: NoDataMoorColor
    }

    static func spec(_ bank: Bank) -> Spec {
        switch bank {
        case .f3:
            Spec(top: 0.700, depth: 0.035, dayPeak: 0.30, nightPeak: 0.27, speed: 0.0018, period: 47,
                 dayColour: NoDataMoorColor(hex: 0x7A8290), nightColour: NoDataMoorColor(hex: 0x3C4350))
        case .f2:
            Spec(top: 0.755, depth: 0.030, dayPeak: 0.34, nightPeak: 0.30, speed: 0.0029, period: 61,
                 dayColour: NoDataMoorColor(hex: 0x7F8795), nightColour: NoDataMoorColor(hex: 0x3C4350))
        case .f1:
            Spec(top: 0.815, depth: 0.045, dayPeak: 0.20, nightPeak: 0.18, speed: 0.0041, period: 73,
                 dayColour: NoDataMoorColor(hex: 0x858D9A), nightColour: NoDataMoorColor(hex: 0x404754))
        }
    }

    /// Discretisation levels K for a bank's gradient (math-A §1.2).
    static let levels = 8
    /// Peak alpha of every wisp (constant, math-A §1.3).
    static let wispPeak = 0.06
    static let wispsPerBank = 3

    /// Ground wisps F0 (math-A §1.4).
    static let groundSpeed = 0.0059
    static let groundPeriod = 89.0
    static let groundCentres = [0.92, 0.96]
    static let groundLength = 0.7
    static let groundThickness = 0.015
    static let groundDayPeak = 0.10
    static let groundNightPeak = 0.08
    static let groundDayColour = NoDataMoorColor(hex: 0x8A919E)
    static let groundNightColour = NoDataMoorColor(hex: 0x404754)

    /// Scene seed s and the two wisp streams derived from it (math-A §6).
    static let sceneSeed: UInt64 = 0x4E4F_4441_5441
    static let wispSalt: UInt64 = 0x46_4F47
    static let groundSalt: UInt64 = 0x5749_5350

    /// Top edge at phase coordinate ξ, with `travel` = σ·t in H units:
    /// e = τ − 0.006 sin(2π(ξ − travel)/0.55) − 0.003 sin(2π(ξ − travel)/0.21 + 1.3).
    static func edge(_ spec: Spec, xi: Double, travel: Double) -> Double {
        let slow = NoDataMoorMotion.travelledPhase(position: xi, travel: travel, wavelength: 0.55)
        let fast = NoDataMoorMotion.travelledPhase(position: xi, travel: travel, wavelength: 0.21)
        return spec.top - 0.006 * sin(slow) - 0.003 * sin(fast + 1.3)
    }

    /// Continuous target alpha ᾱ·β·S(0, δ, depth), before discretisation. `depth` is v − edge.
    static func targetAlpha(peak: Double, beta: Double, depth: Double, bandDepth: Double) -> Double {
        peak * beta * SunnyMath.smoothstep(0, bandDepth, depth)
    }

    /// Stacked alpha of the K nested regions at level `level` (0...levels): A_k = ᾱ·β·S(0, 1, k/K).
    static func levelAlpha(peak: Double, beta: Double, level: Int) -> Double {
        let k = min(max(level, 0), levels)
        return peak * beta * SunnyMath.smoothstep(0, 1, Double(k) / Double(levels))
    }

    /// Alpha the K-level gradient shows at `depth`: the level of the nearest band midpoint.
    static func discretisedAlpha(peak: Double, beta: Double, depth: Double, bandDepth: Double) -> Double {
        guard bandDepth > 0 else { return 0 }
        let position = SunnyMath.finite(depth) / bandDepth * Double(levels) + 0.5
        let level = Int(min(max(position.rounded(.down), 0), Double(levels)))
        return levelAlpha(peak: peak, beta: beta, level: level)
    }

    /// Alpha of region `k` (1...K) in the stacked fill: a_k = 1 − (1 − A_k)/(1 − A_{k−1}). Stacking the regions
    /// with source-over gives A_k in every band.
    static func regionAlpha(peak: Double, beta: Double, level k: Int) -> Double {
        let current = levelAlpha(peak: peak, beta: beta, level: k)
        let previous = levelAlpha(peak: peak, beta: beta, level: k - 1)
        let remaining = 1 - previous
        guard remaining > 0 else { return 0 }
        return 1 - (1 - current) / remaining
    }

    /// A wisp: a soft ellipse inside its bank. `lengthRatio` and `thicknessRatio` are in H, `centreV` is unit height.
    struct Wisp: Equatable, Sendable {
        let bank: Bank
        let u0: Double
        let lengthRatio: Double
        let thicknessRatio: Double
        let centreV: Double

        var topV: Double {
            centreV - thicknessRatio / 2
        }
    }

    /// The nine bank wisps, drawn in order F3, F2, F1. Each draws u₀, ℓ, h, c from one stream.
    static func wisps(seed: UInt64 = sceneSeed ^ wispSalt) -> [Wisp] {
        var rng = SplitMix64(seed: seed)
        var result: [Wisp] = []
        for bank in Bank.allCases {
            let bankSpec = spec(bank)
            for _ in 0..<wispsPerBank {
                let u0 = rng.unit()
                let l = rng.unit()
                let h = rng.unit()
                let c = rng.unit()
                result.append(Wisp(
                    bank: bank,
                    u0: u0,
                    lengthRatio: 0.4 + 0.5 * l,
                    thicknessRatio: 0.012 + 0.008 * h,
                    centreV: bankSpec.top + bankSpec.depth * (0.5 + 0.5 * c)
                ))
            }
        }
        return result
    }

    struct GroundWisp: Equatable, Sendable {
        let u0: Double
        let centreV: Double
    }

    static func groundWisps(seed: UInt64 = sceneSeed ^ groundSalt) -> [GroundWisp] {
        var rng = SplitMix64(seed: seed)
        return groundCentres.map { GroundWisp(u0: rng.unit(), centreV: $0) }
    }

    /// Horizontal centre of a drifting wisp of length `length` in a frame `width` wide, after `drift` points:
    /// mod(u₀(W + L) + drift, W + L) − L/2. The wisp leaves the right edge completely before it re-enters.
    static func driftCentreX(u0: Double, length: Double, width: Double, drift: Double) -> Double {
        let period = width + length
        guard period > 0, period.isFinite else { return 0 }
        return period * SunnyMath.fract(SunnyMath.finite(u0) + SunnyMath.finite(drift) / period) - length / 2
    }

    /// Soft ellipse profile a·(1 − S(0.35, 1, ρ)) as radial stops (math-A §1.6). Shared by the wisps and the deck.
    static let softProfileStops: [(location: Double, factor: Double)] = [
        (0, 1), (0.35, 1), (0.5, 0.865), (0.675, 0.5), (0.85, 0.135), (1, 0),
    ]

    /// Profile value at normalised elliptical radius ρ.
    static func softProfile(_ rho: Double) -> Double {
        1 - SunnyMath.smoothstep(0.35, 1, rho)
    }
}
