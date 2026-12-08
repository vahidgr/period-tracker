import Foundation

/// A specular glint or caustic cell that crosses the glass on a slow sweep and brightens in irregular bursts.
/// Coordinates are unit space. Each sweep runs from just off one edge to just off the other.
struct SunnyGlint: Equatable, Sendable {
    /// Height of the sweep at its horizontal centre, 0...1.
    let lane: Double
    /// Change in height across the full width, so a glint can cross diagonally.
    let slope: Double
    /// Vertical wobble in unit space. Zero for sharp specular streaks, non-zero for caustic cells.
    let wobble: Double
    /// Seconds for one crossing. Non-positive values hold the glint still.
    let period: Double
    /// Start point within a crossing, 0..<1.
    let offset: Double
    let movesRight: Bool
    /// Patch radius as a fraction of the shorter side.
    let radius: Double
    /// Peak brightness, 0...1.
    let strength: Double
    /// Burst rate in bursts per second.
    let burstRate: Double
    let burstPhase: Double
    /// Caustic cells are soft and warm. Specular glints are sharp and stretched sideways.
    let isCaustic: Bool

    /// Progress along one crossing at `time`, in 0..<1.
    func progress(at time: Double) -> Double {
        let cycles = period > 0 && period.isFinite ? SunnyMath.finite(time) / period : 0
        return SunnyMath.fract(offset + cycles)
    }

    /// Centre in unit space. x runs from -0.1 to 1.1 so the patch enters and leaves the frame.
    func centre(at time: Double) -> SunnyPoint {
        let p = progress(at: time)
        let x = -0.1 + 1.2 * (movesRight ? p : 1 - p)
        let wave = wobble * sin(2 * .pi * (SunnyMath.finite(time) * burstRate + burstPhase))
        let y = lane + slope * (x - 0.5) + wave
        return SunnyPoint(x: x, y: SunnyMath.clamp(y, -0.1...1.1))
    }

    /// Brightness 0...1. Reduce Motion turns every sweeping glint off.
    /// Brightness fades in and out at the ends of the crossing, follows the burst envelope, and is capped
    /// inside the central text band by `SunnyLegibility.allowedLift`.
    func brightness(at time: Double, reduceMotion: Bool) -> Double {
        guard !reduceMotion else { return 0 }
        let p = progress(at: time)
        let sweep = SunnyMath.smoothstep(0, 0.15, p) * (1 - SunnyMath.smoothstep(0.85, 1, p))
        let burst = SunnyBursts.envelope(time: time, rate: burstRate, phase: burstPhase)
        let c = centre(at: time)
        let lift = SunnyLegibility.allowedLift(x: c.x, y: c.y)
        return SunnyMath.clamp01(strength * sweep * burst * lift)
    }
}

/// Irregular 0...1 envelope for bursts of light. Two sines at unrelated rates are combined and then sharpened,
/// so the output is 0 for most of the cycle and flares in short bursts.
enum SunnyBursts {
    static func envelope(time: Double, rate: Double, phase: Double) -> Double {
        let t = SunnyMath.finite(time)
        let fast = 0.5 + 0.5 * sin(2 * .pi * (t * rate + phase))
        let slow = 0.5 + 0.5 * sin(2 * .pi * (t * rate * 0.37 + phase * 1.618))
        return SunnyMath.smoothstep(0.55, 1, 0.65 * fast + 0.35 * slow)
    }
}

/// Deterministic glint layouts. The same seed and count always give the same glints.
enum SunnyGlintLayout {
    /// Upper bound on glints, so the number of drawn primitives stays fixed.
    static let maxCount = 12

    /// Negative counts give no glints. Counts above `maxCount` are capped.
    static func glints(seed: UInt64, count: Int) -> [SunnyGlint] {
        var rng = SplitMix64(seed: seed)
        let n = min(max(count, 0), maxCount)
        var glints: [SunnyGlint] = []
        glints.reserveCapacity(n)
        for _ in 0..<n {
            let isCaustic = rng.unit() < 0.3
            glints.append(SunnyGlint(
                lane: rng.unit(in: 0.05...0.95),
                slope: rng.unit(in: -0.3...0.3),
                wobble: isCaustic ? rng.unit(in: 0.03...0.06) : 0,
                period: rng.unit(in: 10...18),
                offset: rng.unit(),
                movesRight: rng.unit() < 0.5,
                radius: rng.unit(in: 0.03...0.05),
                strength: rng.unit(in: 0.6...1),
                burstRate: rng.unit(in: 0.05...0.18),
                burstPhase: rng.unit(),
                isCaustic: isCaustic
            ))
        }
        return glints
    }
}

/// Limits on light inside the central text band. White text over the sunny sky keeps 4.5:1 only if the band
/// stays close to the palette gradient, so glints, caustics and ghosts are cut back there.
enum SunnyLegibility {
    /// The central band is the middle 60% of width and height: 0.2...0.8 in unit space.
    static let bandLow = 0.2
    static let bandHigh = 0.8
    /// Share of full light allowed inside the band. Sized so the band keeps 4.5:1 with the veil below.
    static let centreLiftCap = 0.03
    /// Distance outside the band over which light rises from the cap to full strength.
    static let feather = 0.22
    /// Black veil over the whole sky, at this opacity across the band. Drawn under every light layer.
    static let veilOpacity = 0.25
    /// Fraction of the veil radius where the veil starts to fade. It stays inside 0.6 of max(width, height),
    /// which is beyond the band corners in any frame, so the band always gets the full veil.
    static let veilPlateau = 0.6

    /// Share of full light allowed at a unit point: `centreLiftCap` inside the band, rising to 1 beyond the feather.
    static func allowedLift(x: Double, y: Double) -> Double {
        let px = SunnyMath.finite(x)
        let py = SunnyMath.finite(y)
        let dx = max(bandLow - px, px - bandHigh, 0)
        let dy = max(bandLow - py, py - bandHigh, 0)
        let outside = (dx * dx + dy * dy).squareRoot()
        return centreLiftCap + (1 - centreLiftCap) * SunnyMath.smoothstep(0, feather, outside)
    }

    /// WCAG relative luminance of an sRGB colour whose components are 0...1.
    static func luminance(red: Double, green: Double, blue: Double) -> Double {
        func linear(_ channel: Double) -> Double {
            let c = SunnyMath.clamp01(channel)
            return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    /// White-text contrast ratio over the sky at unit height `y`. The sky is the palette gradient (interpolated in
    /// sRGB), darkened by the veil, plus `additive` light added per channel.
    static func whiteContrast(topHex: UInt32, bottomHex: UInt32, y: Double, veil: Double, additive: Double) -> Double {
        let t = SunnyMath.clamp01(y)
        let keep = 1 - SunnyMath.clamp01(veil)
        let lift = SunnyMath.clamp01(additive)
        func channel(_ shift: UInt32) -> Double {
            let a = Double((topHex >> shift) & 0xFF) / 255
            let b = Double((bottomHex >> shift) & 0xFF) / 255
            return min(1, (a + (b - a) * t) * keep + lift)
        }
        let relative = luminance(red: channel(16), green: channel(8), blue: channel(0))
        return 1.05 / (relative + 0.05)
    }
}
