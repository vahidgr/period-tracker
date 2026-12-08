/// Small deterministic generator (SplitMix64). The same seed always produces the same rain, so the model is testable.
struct RainRandom: Equatable, Sendable {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    /// Next 64 random bits.
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }

    /// Uniform value in 0 ..< 1.
    mutating func unit() -> Double {
        Double(next() >> 11) * (1.0 / 9_007_199_254_740_992.0)
    }

    /// Uniform value in low ..< high. Returns low when the range is empty or inverted.
    mutating func range(_ low: Double, _ high: Double) -> Double {
        guard high > low else { return low }
        return low + (high - low) * unit()
    }

    /// True with the given probability, clamped to 0 through 1.
    mutating func chance(_ probability: Double) -> Bool {
        unit() < min(max(probability, 0), 1)
    }
}
