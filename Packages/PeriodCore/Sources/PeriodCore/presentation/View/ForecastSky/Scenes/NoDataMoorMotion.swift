import Foundation

/// Time dependence of the noData moor scene (math-A §3). A nil time, or a non-finite one, is the frozen frame: every
/// element takes its frozen value (deck 0, fog travel 0, breathing factor 1, cat's-paw alpha 0).
enum NoDataMoorMotion {
    struct FogState: Equatable, Sendable {
        /// σ·t in H units.
        let travel: Double
        /// Breathing factor β(t).
        let beta: Double
    }

    struct CatsPaw: Equatable, Sendable {
        /// p in 0...1 across the 14 s crossing; 0 outside it.
        let progress: Double
        /// 0.5·sin²(πp) during the crossing, 0 otherwise.
        let alpha: Double
    }

    /// Everything the painter needs for one frame.
    struct Snapshot: Equatable, Sendable {
        let deckOffset: Double
        let fog: [NoDataMoorFog.Bank: FogState]
        let ground: FogState
        let catsPaw: CatsPaw
    }

    static let fogBreathingDepth = 0.12
    static let twinkleDepth = 0.15
    static let catsPawCycle = 40.0
    static let catsPawCrossing = 14.0
    static let catsPawPeak = 0.5

    static func snapshot(time: Double?, frame: NoDataMoorFrame) -> Snapshot {
        let live = validTime(time)
        var fog: [NoDataMoorFog.Bank: FogState] = [:]
        for bank in NoDataMoorFog.Bank.allCases {
            let spec = NoDataMoorFog.spec(bank)
            fog[bank] = FogState(
                travel: travel(speed: spec.speed, time: live),
                beta: modulation(depth: fogBreathingDepth, period: spec.period, phase: 0, time: live)
            )
        }
        return Snapshot(
            deckOffset: NoDataMoorDeck.offset(time: live, frame: frame),
            fog: fog,
            ground: FogState(
                travel: travel(speed: NoDataMoorFog.groundSpeed, time: live),
                beta: modulation(depth: fogBreathingDepth, period: NoDataMoorFog.groundPeriod, phase: 0, time: live)
            ),
            catsPaw: catsPaw(time: live)
        )
    }

    /// 1 + depth·sin(2πt/P + φ), with the phase reduced first so large times keep precision. Frozen gives 1.
    static func modulation(depth: Double, period: Double, phase: Double, time: Double?) -> Double {
        guard let t = validTime(time), period > 0, period.isFinite else { return 1 }
        return 1 + depth * sin(2 * Double.pi * SunnyMath.fract(t / period) + phase)
    }

    /// Phase 2πξ/λ − 2π·fract(travel/λ), which equals 2π(ξ − travel)/λ modulo 2π.
    static func travelledPhase(position: Double, travel: Double, wavelength: Double) -> Double {
        let x = SunnyMath.finite(position)
        return 2 * Double.pi * x / wavelength - 2 * Double.pi * SunnyMath.fract(SunnyMath.finite(travel) / wavelength)
    }

    /// The cat's-paw: a 40 s cycle with a 14 s crossing in the first part of the cycle.
    static func catsPaw(time: Double?) -> CatsPaw {
        guard let t = validTime(time) else { return CatsPaw(progress: 0, alpha: 0) }
        let cycle = catsPawCycle * SunnyMath.fract(t / catsPawCycle)
        guard cycle < catsPawCrossing else { return CatsPaw(progress: 0, alpha: 0) }
        let p = cycle / catsPawCrossing
        let s = sin(Double.pi * p)
        return CatsPaw(progress: p, alpha: catsPawPeak * s * s)
    }

    private static func travel(speed: Double, time: Double?) -> Double {
        guard let t = time else { return 0 }
        return speed * t
    }

    /// Non-finite times are treated as frozen.
    static func validTime(_ time: Double?) -> Double? {
        guard let t = time, t.isFinite else { return nil }
        return t
    }
}
