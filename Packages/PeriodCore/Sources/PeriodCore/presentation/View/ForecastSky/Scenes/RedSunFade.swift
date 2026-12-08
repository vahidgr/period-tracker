import Foundation

/// The red sun's fade: a smooth, periodic envelope that slowly dims and brightens the sun.
/// The envelope stays in 0...1, so the strength stays inside `strengthRange`.
struct RedSunFade: Equatable, Sendable {
    /// Shortest and longest fade cycle, in seconds.
    static let periodRange: ClosedRange<Double> = 10...16
    static let defaultPeriod = 13.0
    /// Strength at the dimmest and brightest points of the cycle.
    static let strengthRange: ClosedRange<Double> = 0.22...0.48
    /// Strength held under Reduce Motion: the middle of `strengthRange`.
    static let staticStrength = 0.35
    /// Largest share of the disc radius the sun sinks behind the horizon, at its dimmest. The sun never fully sets.
    static let maximumSink = 0.35
    /// Envelope for a non-finite time: the middle of the cycle, which maps to `staticStrength`.
    private static let staticEnvelope = 0.5

    /// Cycle length in seconds, within `periodRange`.
    let period: Double

    init(period: Double = RedSunFade.defaultPeriod) {
        guard period.isFinite else {
            self.period = Self.defaultPeriod
            return
        }
        self.period = min(max(period, Self.periodRange.lowerBound), Self.periodRange.upperBound)
    }

    /// Brightness envelope in 0...1 at `time` seconds. Periodic with `period`, and it eases in and out of
    /// both the dimmest and the brightest point.
    func envelope(at time: Double) -> Double {
        guard time.isFinite else { return Self.staticEnvelope }
        let angle = 2 * Double.pi * RedSunMath.wrapped(time, modulus: period) / period
        let swell = RedSunMath.smoothstep(0.5 - 0.5 * cos(angle))
        let ripple = 0.05 * sin(3 * angle + 0.7)
        return RedSunMath.clamped01(swell + ripple)
    }

    /// Sun strength at `time`, within `strengthRange`.
    func strength(at time: Double) -> Double {
        let range = Self.strengthRange
        return range.lowerBound + (range.upperBound - range.lowerBound) * envelope(at: time)
    }

    /// Strength for the frame: the fade cycle normally, or the static strength under Reduce Motion.
    func strength(at time: Double, reduceMotion: Bool) -> Double {
        reduceMotion ? Self.staticStrength : strength(at: time)
    }

    /// Share of the disc radius that sits below the horizon. The dimmer the sun, the further it sinks.
    func sink(at time: Double, reduceMotion: Bool) -> Double {
        let range = Self.strengthRange
        let share = (strength(at: time, reduceMotion: reduceMotion) - range.lowerBound)
            / (range.upperBound - range.lowerBound)
        return Self.maximumSink * (1 - RedSunMath.clamped01(share))
    }
}
