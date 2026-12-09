import Foundation

/// One stop of a radial falloff: a fraction of the outer radius, and the alpha at that fraction.
struct SunnyStop: Equatable, Sendable {
    let fraction: Double
    let alpha: Double
}

/// A god-ray beam: a soft wedge that leaves the sun toward the lower left.
struct SunnyRay: Equatable, Sendable {
    /// Base direction in radians. Screen y grows downward, so 3π/4 points down and to the left.
    let angle: Double
    /// Half of the beam's angular width, in radians.
    let halfWidth: Double
    /// Reach as a fraction of the frame diagonal. The beam fades to nothing at its end.
    let reach: Double
    /// Alpha at the sun.
    let strength: Double
}

/// A lens ghost: a disc with a chromatic rim, placed on the optical axis, the line through the frame centre and the sun.
struct SunnyFlareGhost: Equatable, Sendable {
    /// Centre in unit space.
    let centre: SunnyPoint
    /// Radius as a fraction of the shorter side.
    let radius: Double
    /// Peak alpha, 0...1, before the legibility cap.
    let strength: Double
}

/// The sun and what it throws: bloom, corona, god rays, a streak and lens ghosts.
enum SunnyOptics {
    /// Sun centre in unit space: high in the top-right corner, outside the central band.
    static let sunUnit = SunnyPoint(x: 0.9, y: 0.1)
    /// Disc and bloom radii, as fractions of the shorter side.
    static let discRadius = 0.035
    static let bloomRadius = 0.35
    /// Corona radius, as a fraction of the shorter side.
    static let coronaRadius = 0.18
    /// Bloom falloff. From 40% of its radius outward it stays at or below 0.04, so the bloom cannot lift the text band.
    static let bloomStops: [SunnyStop] = [
        SunnyStop(fraction: 0, alpha: 1),
        SunnyStop(fraction: 0.12, alpha: 0.5),
        SunnyStop(fraction: 0.25, alpha: 0.12),
        SunnyStop(fraction: 0.4, alpha: 0.04),
        SunnyStop(fraction: 0.7, alpha: 0.01),
        SunnyStop(fraction: 1, alpha: 0),
    ]
    /// Ray turn rate in radians per second: one full turn about every three minutes.
    static let rayTurnRate = 0.035
    /// Upper bound on rays, so the number of drawn beams stays fixed.
    static let maxRays = 9

    /// Alpha of the bloom at `distance` from the sun, with `radius` as its outer radius. Both in points.
    /// Non-finite distances and empty radii give 0.
    static func bloomAlpha(distance: Double, radius: Double) -> Double {
        guard distance.isFinite, radius.isFinite, radius > 0 else { return 0 }
        return falloff(bloomStops, at: distance / radius)
    }

    /// Bloom alpha at the band point nearest the sun, for one frame. This is the most light the bloom can put into
    /// the text band, so it bounds the legibility budget.
    static func bloomAlphaAtBand(for frame: SunnyFrame) -> Double {
        let nearest = SunnyPoint(
            x: SunnyMath.clamp(sunUnit.x, SunnyLegibility.bandLow...SunnyLegibility.bandHigh),
            y: SunnyMath.clamp(sunUnit.y, SunnyLegibility.bandLow...SunnyLegibility.bandHigh)
        )
        let sun = frame.point(sunUnit)
        let edge = frame.point(nearest)
        let distance = ((edge.x - sun.x) * (edge.x - sun.x) + (edge.y - sun.y) * (edge.y - sun.y)).squareRoot()
        return bloomAlpha(distance: distance, radius: frame.shorter * bloomRadius)
    }

    /// Piecewise-linear alpha through `stops`, which must be sorted by fraction and start at 0.
    /// Beyond the last stop the alpha is the last stop's alpha.
    static func falloff(_ stops: [SunnyStop], at fraction: Double) -> Double {
        let r = SunnyMath.clamp01(fraction)
        for index in stops.indices.dropFirst() {
            let a = stops[index - 1]
            let b = stops[index]
            if r <= b.fraction {
                let span = b.fraction - a.fraction
                let t = span > 0 ? (r - a.fraction) / span : 1
                return a.alpha + (b.alpha - a.alpha) * t
            }
        }
        return stops.last?.alpha ?? 0
    }

    /// Angle added to every ray at `time`: a slow turn about the sun, held at 0 under Reduce Motion.
    static func rayRotation(time: Double, reduceMotion: Bool) -> Double {
        guard !reduceMotion else { return 0 }
        return SunnyMath.fract(SunnyMath.finite(time) * rayTurnRate / (2 * .pi)) * 2 * .pi
    }

    /// Corona breathing: 0.94...1.0 on a 7 second cycle. Held at 1 under Reduce Motion.
    static func coronaPulse(time: Double, reduceMotion: Bool) -> Double {
        guard !reduceMotion else { return 1 }
        return 0.97 + 0.03 * sin(2 * .pi * SunnyMath.finite(time) / 7)
    }

    /// A fixed fan of rays spread about 60 degrees around the down-left direction. Same seed, same fan.
    static func rays(seed: UInt64, count: Int) -> [SunnyRay] {
        var rng = SplitMix64(seed: seed ^ 0x5241_5953)
        let n = min(max(count, 0), maxRays)
        return (0..<n).map { _ in
            SunnyRay(
                angle: 3 * Double.pi / 4 + rng.unit(in: -0.5...0.5),
                halfWidth: rng.unit(in: 0.02...0.045),
                reach: rng.unit(in: 0.34...0.40),
                strength: rng.unit(in: 0.05...0.07)
            )
        }
    }
}

/// Lens ghosts. Each chain runs from the sun toward a frame corner on the optical axis, the line through the frame
/// centre (0.5, 0.5) and the sun (0.9, 0.1), which is x + y = 1. Both targets lie on that line, so every ghost does.
enum SunnyFlares {
    static let chainTargets: [SunnyPoint] = [SunnyPoint(x: 1, y: 0), SunnyPoint(x: 0, y: 1)]
    /// Positions along each chain: 0 is the sun, 1 is the corner.
    static let chainSteps: [Double] = [0.22, 0.44, 0.66, 0.88]

    /// Every chain step toward every target, each with a seeded radius and strength. Same seed, same ghosts.
    static func ghosts(seed: UInt64) -> [SunnyFlareGhost] {
        var rng = SplitMix64(seed: seed ^ 0x4748_5354)
        let sun = SunnyOptics.sunUnit
        var ghosts: [SunnyFlareGhost] = []
        for target in chainTargets {
            for step in chainSteps {
                let centre = SunnyPoint(
                    x: sun.x + step * (target.x - sun.x),
                    y: sun.y + step * (target.y - sun.y)
                )
                ghosts.append(SunnyFlareGhost(
                    centre: centre,
                    radius: rng.unit(in: 0.02...0.04),
                    strength: rng.unit(in: 0.3...0.6)
                ))
            }
        }
        return ghosts
    }

    /// Alpha of a ghost after the legibility cap: its strength times the share of light allowed at its centre.
    static func alpha(of ghost: SunnyFlareGhost) -> Double {
        SunnyMath.clamp01(ghost.strength) * SunnyLegibility.allowedLift(x: ghost.centre.x, y: ghost.centre.y)
    }
}
