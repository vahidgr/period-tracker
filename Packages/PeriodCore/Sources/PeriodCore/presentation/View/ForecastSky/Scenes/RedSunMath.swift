import Foundation

/// Numeric helpers shared by the red sun scene models. Pure and deterministic.
enum RedSunMath {
    /// `value` clamped to 0...1. NaN becomes 0; infinities clamp to the nearest end.
    static func clamped01(_ value: Double) -> Double {
        guard !value.isNaN else { return 0 }
        return min(max(value, 0), 1)
    }

    /// Hermite smoothstep of `value` clamped to 0...1: 0 at 0, 1 at 1, and flat at both ends.
    static func smoothstep(_ value: Double) -> Double {
        let t = clamped01(value)
        return t * t * (3 - 2 * t)
    }

    /// `value` wrapped into 0..<modulus. Returns 0 when the modulus is not a positive finite number
    /// or the value is not finite.
    static func wrapped(_ value: Double, modulus: Double) -> Double {
        guard modulus > 0, modulus.isFinite, value.isFinite else { return 0 }
        let remainder = value.truncatingRemainder(dividingBy: modulus)
        let positive = remainder < 0 ? remainder + modulus : remainder
        return positive < modulus ? positive : 0
    }
}
