import CoreGraphics
import Foundation

/// One lightning strike, fully determined by its seed. The event has a stepped leader (a faint pre-flash), then
/// 1 to 4 return strokes inside about 250 ms, each dimmer and jittered, then an irregular afterglow. The whole event
/// lasts `duration` (0.5 s, the single flash the Forecast spec allows). Its envelope depends only on time.
struct LightningStrike: Equatable, Sendable {
    /// One return stroke. Strokes share the channel, but each has its own jitter, brightness and decay.
    struct Stroke: Equatable, Sendable {
        /// Seconds after the strike began.
        let start: Double
        /// Peak brightness, 0...1. Each later stroke is dimmer than the one before it.
        let peak: Double
        /// Exponential release time constant, in seconds.
        let decay: Double
        let channel: LightningBolt
    }

    static let flashDuration: Double = 0.5
    static let strokeCountRange: ClosedRange<Int> = 1...4
    private static let fadeOutDuration: Double = 0.08
    private static let leaderStepCount = 4

    let seed: UInt64
    /// The base channel. The first return stroke draws it exactly; the leader follows its trunk.
    let bolt: LightningBolt
    let strokes: [Stroke]
    let leaderStepTimes: [Double]
    let leaderStepLevels: [Double]
    let afterglowStart: Double
    let afterglowPeak: Double
    let afterglowDecay: Double
    let flickerSeed: UInt64

    var duration: Double { Self.flashDuration }

    var origin: CGPoint { bolt.origin }

    /// Builds a strike inside `bounds`. The channel starts on the cloud base at a random x, found by `cloudBaseY`,
    /// and ends below it. Returns nil for empty, negative or non-finite bounds, and when there is no room below the base.
    static func make(seed: UInt64, in bounds: CGRect, cloudBaseY: (CGFloat) -> CGFloat) -> LightningStrike? {
        guard LightningBolt.isUsable(bounds) else { return nil }
        var random = ThunderRandom(seed: seed)

        let originX = bounds.minX + bounds.width * CGFloat(0.14 + 0.72 * random.unit())
        let originY = cloudBaseY(originX)
        guard originY.isFinite, originY >= bounds.minY, originY < bounds.maxY - 16 else { return nil }

        let targetY = bounds.minY + bounds.height * CGFloat(0.62 + 0.28 * random.unit())
        let terminusY = min(bounds.maxY - 4, max(targetY, originY + bounds.height * 0.25))
        guard terminusY - originY > 8 else { return nil }
        let terminusX = min(max(originX + bounds.width * CGFloat(0.16 * random.signed()), bounds.minX + 4), bounds.maxX - 4)

        guard let bolt = LightningBolt.generate(
            seed: random.next(),
            from: CGPoint(x: originX, y: originY),
            to: CGPoint(x: terminusX, y: terminusY),
            in: bounds
        ) else { return nil }

        let count = strokeCount(forUnit: random.unit())
        var strokes: [Stroke] = []
        var start = 0.072 + random.range(0, 0.006)
        var peak = 1.0
        for index in 0..<count {
            if index > 0 {
                start += random.range(0.028, 0.06)
                peak *= random.range(0.55, 0.8)
            }
            let channel: LightningBolt
            if index == 0 {
                channel = bolt
            } else {
                channel = bolt.jittered(using: &random, amount: 1.4)
            }
            let decay = random.range(0.030, 0.050)
            strokes.append(Stroke(start: start, peak: peak, decay: decay, channel: channel))
        }

        var leaderTimes: [Double] = []
        var leaderLevels: [Double] = []
        for step in 0..<leaderStepCount {
            leaderTimes.append(Double(step) * 0.017 + random.range(0, 0.003))
            leaderLevels.append(0.14 * random.range(0.6, 1.0))
        }

        let lastStart = strokes.last?.start ?? start
        return LightningStrike(
            seed: seed,
            bolt: bolt,
            strokes: strokes,
            leaderStepTimes: leaderTimes,
            leaderStepLevels: leaderLevels,
            afterglowStart: lastStart + 0.02,
            afterglowPeak: random.range(0.18, 0.26),
            afterglowDecay: random.range(0.10, 0.14),
            flickerSeed: random.next()
        )
    }

    /// 1 (25%), 2 (35%), 3 (25%) or 4 (15%) return strokes, from a unit random value.
    static func strokeCount(forUnit unit: Double) -> Int {
        if unit < 0.25 { return 1 }
        if unit < 0.60 { return 2 }
        if unit < 0.85 { return 3 }
        return 4
    }

    /// Brightness of the whole event at `time` seconds after the strike began, in 0...1. Drives the cloud and sky light.
    func envelope(at time: Double) -> Double {
        guard time >= 0, time < duration else { return 0 }
        var raw = rawLeader(at: time) + rawAfterglow(at: time)
        for stroke in strokes {
            raw += Self.release(time, start: stroke.start, attack: 0.003, decay: stroke.decay) * stroke.peak
        }
        return Self.clamp01(raw * taper(at: time))
    }

    /// Brightness of one return stroke (its channel), 0...1. Out-of-range indices return 0.
    func strokeLevel(_ index: Int, at time: Double) -> Double {
        guard strokes.indices.contains(index) else { return 0 }
        let stroke = strokes[index]
        let raw = Self.release(time, start: stroke.start, attack: 0.003, decay: stroke.decay) * stroke.peak
        return Self.clamp01(raw * taper(at: time))
    }

    /// Brightness of the stepped leader, 0...1.
    func leaderLevel(at time: Double) -> Double {
        Self.clamp01(rawLeader(at: time) * taper(at: time))
    }

    /// How many leader steps have happened by `time`. Each step reveals a longer part of the faint leader.
    func leaderStepsRevealed(at time: Double) -> Int {
        leaderStepTimes.filter { $0 <= time }.count
    }

    private func rawLeader(at time: Double) -> Double {
        var sum = 0.0
        for (start, level) in zip(leaderStepTimes, leaderStepLevels) {
            sum += Self.release(time, start: start, attack: 0.002, decay: 0.009) * level
        }
        return sum
    }

    private func rawAfterglow(at time: Double) -> Double {
        guard time >= afterglowStart else { return 0 }
        let flicker = 0.55 + 0.45 * ThunderNoise.value(x: time * 45, y: 0, seed: flickerSeed)
        let elapsed = time - afterglowStart
        return afterglowPeak * exp(-elapsed / max(afterglowDecay, 1e-3)) * flicker
    }

    /// Fades the event out over its last `fadeOutDuration`, so it reaches zero exactly at `duration`.
    private func taper(at time: Double) -> Double {
        guard time >= 0, time < duration else { return 0 }
        let fadeStart = duration - Self.fadeOutDuration
        guard time > fadeStart else { return 1 }
        return max(0, (duration - time) / Self.fadeOutDuration)
    }

    /// Fast smoothstep attack, then an exponential release. The release is monotonic after the attack.
    static func release(_ time: Double, start: Double, attack: Double, decay: Double) -> Double {
        guard time >= start else { return 0 }
        let elapsed = time - start
        if elapsed < attack {
            let x = elapsed / attack
            return x * x * (3 - 2 * x)
        }
        return exp(-(elapsed - attack) / max(decay, 1e-6))
    }

    private static func clamp01(_ value: Double) -> Double {
        min(max(value, 0), 1)
    }
}
