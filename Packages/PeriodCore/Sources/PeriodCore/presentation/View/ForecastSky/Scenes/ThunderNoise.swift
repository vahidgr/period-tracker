import Foundation

/// Deterministic value noise and fractal (fBm) sums, all in 0...1. Shapes cloud silhouettes and billow sizes.
/// Pure and allocation-free; non-finite input returns the neutral value 0.5.
enum ThunderNoise {
    /// Hash of a lattice point, uniform in 0...1.
    static func lattice(_ x: Int64, _ y: Int64, seed: UInt64) -> Double {
        var h = seed &+ (UInt64(bitPattern: x) &* 0x9E37_79B9_7F4A_7C15)
        h = h ^ (UInt64(bitPattern: y) &* 0xC2B2_AE3D_27D4_EB4F)
        h = (h ^ (h >> 30)) &* 0xBF58_476D_1CE4_E5B9
        h = (h ^ (h >> 27)) &* 0x94D0_49BB_1331_11EB
        h = h ^ (h >> 31)
        return Double(h >> 11) * (1.0 / 9_007_199_254_740_992.0)
    }

    /// Smooth 2-D value noise in 0...1.
    static func value(x: Double, y: Double, seed: UInt64) -> Double {
        guard x.isFinite, y.isFinite else { return 0.5 }
        let floorX = clampedFloor(x)
        let floorY = clampedFloor(y)
        let tx = fade(x - floorX)
        let ty = fade(y - floorY)
        let ix = Int64(floorX)
        let iy = Int64(floorY)
        let a = lattice(ix, iy, seed: seed)
        let b = lattice(ix + 1, iy, seed: seed)
        let c = lattice(ix, iy + 1, seed: seed)
        let d = lattice(ix + 1, iy + 1, seed: seed)
        let top = a + (b - a) * tx
        let bottom = c + (d - c) * tx
        return top + (bottom - top) * ty
    }

    /// Fractal sum of `octaves` value-noise layers, normalised to 0...1. Zero octaves returns 0.5.
    static func fbm(x: Double, y: Double, seed: UInt64, octaves: Int) -> Double {
        guard octaves > 0 else { return 0.5 }
        var sum = 0.0
        var norm = 0.0
        var amplitude = 0.5
        var frequency = 1.0
        for octave in 0..<octaves {
            let octaveSeed = seed &+ (UInt64(octave) &* 0x632B_E59B_D9B4_E019)
            sum += amplitude * value(x: x * frequency, y: y * frequency, seed: octaveSeed)
            norm += amplitude
            amplitude *= 0.5
            frequency *= 2.03
        }
        return sum / norm
    }

    private static func clampedFloor(_ value: Double) -> Double {
        min(max(value.rounded(.down), -1e9), 1e9)
    }

    /// Perlin's quintic fade, 6t^5 - 15t^4 + 10t^3, clamped to 0...1. It maps 0 to 0, 0.5 to 0.5 and 1 to 1. Its first
    /// and second derivatives are zero at both ends, so the noise has continuous second derivatives (C2) across
    /// lattice cells, with no visible creases in the cloud shapes.
    static func fade(_ t: Double) -> Double {
        let c = min(max(t, 0), 1)
        return c * c * c * (c * (6 * c - 15) + 10)
    }
}
