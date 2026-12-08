import Foundation

/// Sandy wind: a bounded set of sand grains streaming across the lower and middle screen.
///
/// A grain's position is a closed-form function of time, so the layout is deterministic and wraps inside its box.
/// Gusts come once per `gustPeriod` (8 to 12 seconds), and each gust carries three swirls.
struct SandWind: Sendable {
    /// Upper bound on grains, to keep the Canvas cheap.
    static let maximumGrainCount = 300
    static let gustPeriodRange: ClosedRange<Double> = 8...12
    static let defaultGustPeriod = 10.0

    /// One grain of sand or dust. `startShare` and `lane` are 0...1 across the box the grain moves in.
    struct Grain: Sendable, Equatable {
        let startShare: Double
        let lane: Double
        /// Points per second at unit travel.
        let speed: Double
        /// Streak length in points at full gust.
        let length: Double
        /// 0 is the first tint in the scene's ramp, 1 the last.
        let tint: Double
        /// Base opacity, 0...1.
        let opacity: Double
        let swirlPhase: Double
        let swirlRate: Double
    }

    /// The grains, in a fixed order.
    let grains: [Grain]
    /// Seconds per gust, within `gustPeriodRange`.
    let gustPeriod: Double
    private let gustOffset: Double

    /// The scene's sand.
    static let standard = SandWind(count: maximumGrainCount, seed: 0x5A4D_0C7E, gustPeriod: 9)

    /// The scene's sand, or no sand under Reduce Motion, where the sand is motion.
    static func forMotion(reduceMotion: Bool) -> SandWind {
        reduceMotion ? SandWind(count: 0, seed: 0) : standard
    }

    /// Seeded layout. Counts are clamped to 0...300. Gust periods are clamped to 8...12 seconds, and a non-finite
    /// period uses the default.
    init(count: Int, seed: UInt64, gustPeriod: Double = SandWind.defaultGustPeriod) {
        let grainCount = min(max(count, 0), Self.maximumGrainCount)
        let period = gustPeriod.isFinite ? gustPeriod : Self.defaultGustPeriod
        self.gustPeriod = min(max(period, Self.gustPeriodRange.lowerBound), Self.gustPeriodRange.upperBound)
        var random = RedSunRandom(seed: seed)
        self.grains = (0..<grainCount).map { _ -> Grain in
            Grain(
                startShare: random.nextUnit(),
                lane: pow(random.nextUnit(), 0.75),
                speed: random.next(in: 40...150),
                length: random.next(in: 10...34),
                tint: random.nextUnit(),
                opacity: random.next(in: 0.3...0.9),
                swirlPhase: random.next(in: 0...(2 * Double.pi)),
                swirlRate: random.next(in: 0.2...0.7)
            )
        }
        self.gustOffset = random.next(in: 0...10)
    }

    /// Gust intensity in 0...1 at `time`. It peaks once per `gustPeriod`, and its swirls are periodic in the same period.
    func gust(at time: Double) -> Double {
        guard time.isFinite else { return 0 }
        let phase = 2 * Double.pi * (time + gustOffset) / gustPeriod
        let pulse = max(0, 0.5 - 0.5 * cos(phase))
        let swirl = 0.5 + 0.5 * sin(3 * phase)
        return RedSunMath.clamped01(0.1 + 0.6 * pow(pulse, 1.5) + 0.3 * pulse * swirl)
    }

    /// Distance the wind has carried the grains, in unit-speed seconds. This is the closed-form integral of the
    /// gust-modulated speed (0.45 + 0.9 times the gust pulse), so it only moves forward.
    func travel(at time: Double) -> Double {
        guard time.isFinite else { return 0 }
        let shifted = time + gustOffset
        let omega = 2 * Double.pi / gustPeriod
        return 0.9 * shifted - 0.45 * sin(omega * shifted) / omega
    }

    /// Head position of a grain inside a `width` by `height` box at `time`. The x value always wraps inside the
    /// box, and the y value is clamped to it. The swirl makes the grain wobble more in a gust.
    func position(of grain: Grain, at time: Double, width: Double, height: Double) -> (x: Double, y: Double) {
        guard width.isFinite, height.isFinite, width > 0, height > 0, time.isFinite else { return (0, 0) }
        let x = RedSunMath.wrapped(grain.startShare * width + grain.speed * travel(at: time), modulus: width)
        let swirl = (4 + 10 * gust(at: time)) * sin(2 * Double.pi * grain.swirlRate * time + grain.swirlPhase)
        let y = min(max(grain.lane * height + swirl, 0), height)
        return (x, y)
    }
}
