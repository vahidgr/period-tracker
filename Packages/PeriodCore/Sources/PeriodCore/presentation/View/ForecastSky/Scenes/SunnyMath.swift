import CoreGraphics
import Foundation

/// Deterministic pseudo-random generator (SplitMix64). The same seed always gives the same sequence, so layouts
/// are reproducible and the scene needs no global or shared random state.
struct SplitMix64: RandomNumberGenerator, Sendable {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// Uniform value in 0..<1, built from the top 53 bits of the next output.
    mutating func unit() -> Double {
        Double(next() >> 11) * 0x1.0p-53
    }

    /// Uniform value in the closed range.
    mutating func unit(in range: ClosedRange<Double>) -> Double {
        range.lowerBound + (range.upperBound - range.lowerBound) * unit()
    }
}

/// A point in unit space (0...1 across the frame), or in points once mapped by `SunnyFrame`.
struct SunnyPoint: Equatable, Sendable {
    var x: Double
    var y: Double
}

/// Numeric helpers for the sunny scene. Every helper accepts any input: NaN and infinity never escape.
enum SunnyMath {
    /// Replaces NaN and infinities with 0.
    static func finite(_ value: Double) -> Double {
        value.isFinite ? value : 0
    }

    /// Clamps to the range. NaN becomes the lower bound.
    static func clamp(_ value: Double, _ range: ClosedRange<Double>) -> Double {
        guard !value.isNaN else { return range.lowerBound }
        return min(range.upperBound, max(range.lowerBound, value))
    }

    /// Clamps to 0...1. NaN becomes 0.
    static func clamp01(_ value: Double) -> Double {
        clamp(value, 0...1)
    }

    /// Hermite step: 0 at `edge0`, 1 at `edge1`. Equal edges give a hard step.
    static func smoothstep(_ edge0: Double, _ edge1: Double, _ value: Double) -> Double {
        guard edge0 != edge1 else { return value < edge0 ? 0 : 1 }
        let t = clamp01((value - edge0) / (edge1 - edge0))
        return t * t * (3 - 2 * t)
    }

    /// Fractional part in 0..<1. Non-finite input gives 0.
    static func fract(_ value: Double) -> Double {
        guard value.isFinite else { return 0 }
        let part = value - floor(value)
        return part >= 1 ? 0 : part
    }

    /// A length in points: NaN, infinity and negative values become 0.
    static func length(_ value: Double) -> Double {
        value.isFinite && value > 0 ? value : 0
    }
}

/// The drawable area of the sunny scene in points. Zero, negative and non-finite sides count as empty.
struct SunnyFrame: Equatable, Sendable {
    let width: Double
    let height: Double

    init(width: Double, height: Double) {
        self.width = SunnyMath.length(width)
        self.height = SunnyMath.length(height)
    }

    init(size: CGSize) {
        self.init(width: Double(size.width), height: Double(size.height))
    }

    var isEmpty: Bool {
        width == 0 || height == 0
    }

    /// The shorter side. Radii and glint sizes use it, so shapes keep their proportions at any size.
    var shorter: Double {
        min(width, height)
    }

    /// Length of the diagonal. Ray reach uses it.
    var diagonal: Double {
        (width * width + height * height).squareRoot()
    }

    /// Maps unit space to points. Input is sanitised, so the result is always finite.
    func point(_ unit: SunnyPoint) -> SunnyPoint {
        SunnyPoint(x: SunnyMath.finite(unit.x) * width, y: SunnyMath.finite(unit.y) * height)
    }
}
