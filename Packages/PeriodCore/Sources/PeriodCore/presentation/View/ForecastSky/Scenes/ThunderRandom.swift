import Foundation

/// Deterministic SplitMix64 generator. The same seed always yields the same sequence, so bolt geometry,
/// stroke jitter and strike timing can be reproduced exactly in tests.
struct ThunderRandom: RandomNumberGenerator, Sendable {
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

    /// Uniform in [0, 1).
    mutating func unit() -> Double {
        Double(next() >> 11) * (1.0 / 9_007_199_254_740_992.0)
    }

    /// Uniform in [lower, upper). Safe for any ordering of the bounds.
    mutating func range(_ lower: Double, _ upper: Double) -> Double {
        lower + (upper - lower) * unit()
    }

    /// Uniform in [-1, 1).
    mutating func signed() -> Double {
        unit() * 2 - 1
    }

    mutating func chance(_ probability: Double) -> Bool {
        unit() < probability
    }
}
