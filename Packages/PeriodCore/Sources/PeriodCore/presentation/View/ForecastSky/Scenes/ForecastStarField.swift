/// The night star field (math-A §1.10). The field is fixed by its seed: the first N stars do not depend on N, so a
/// smaller canvas shows a prefix of the same stars.
struct ForecastStarField {
    struct Star: Equatable, Sendable {
        /// Horizontal unit position.
        let u: Double
        /// Vertical unit position. Density falls to 0 at v = 0.38.
        let v: Double
        /// Radius in points.
        let radius: Double
        /// Alpha before twinkle.
        let baseAlpha: Double
        /// Twinkle period in seconds.
        let period: Double
        /// Twinkle phase in radians.
        let phase: Double
    }

    static let seed: UInt64 = 0x53_5441_5253
    /// Stars at the reference canvas (393 × 852 pt) and its area.
    static let referenceCount = 22.0
    static let referenceArea = 334_836.0
    /// Upper bound on the count, so a degenerate canvas cannot allocate without limit.
    static let maximumCount = 1_000
    /// Top of the density falloff in unit height.
    static let fieldBottom = 0.38

    /// N = round(22·W·H/334 836), at least 0 and at most `maximumCount`. Zero or invalid sides give 0.
    static func count(width: Double, height: Double) -> Int {
        let area = SunnyMath.length(width) * SunnyMath.length(height)
        let raw = (referenceCount * area / referenceArea).rounded()
        return min(Int(min(raw, Double(maximumCount))), maximumCount)
    }

    /// The first `count` stars of the field. Six draws per star: u, v, radius, α₀, P, φ.
    static func stars(count: Int, seed: UInt64 = ForecastStarField.seed) -> [Star] {
        guard count > 0 else { return [] }
        var rng = SplitMix64(seed: seed)
        var result: [Star] = []
        result.reserveCapacity(min(count, maximumCount))
        for _ in 0..<min(count, maximumCount) {
            let r1 = rng.unit()
            let r2 = rng.unit()
            let r3 = rng.unit()
            let r4 = rng.unit()
            let r5 = rng.unit()
            let r6 = rng.unit()
            result.append(Star(
                u: r1,
                v: fieldBottom * (1 - (1 - r2).squareRoot()),
                radius: 0.6 + 0.6 * r3,
                baseAlpha: 0.25 + 0.30 * r4,
                period: 3 + 4 * r5,
                phase: 2 * Double.pi * r6
            ))
        }
        return result
    }

    /// Alpha before the text-band cap: α₀ at a frozen time (nil), otherwise α₀·(1 + 0.15 sin(2πt/P + φ)).
    static func alpha(of star: Star, time: Double?) -> Double {
        star.baseAlpha * NoDataMoorMotion.modulation(
            depth: NoDataMoorMotion.twinkleDepth, period: star.period, phase: star.phase, time: time
        )
    }
}
