import Foundation

/// Seeded strike timing: a random interval of 6 to 14 seconds between strikes, as the Forecast spec requires.
/// The same seed always gives the same sequence of intervals and strike seeds.
struct LightningSchedule: Sendable {
    static let minimumInterval: Double = 6
    static let maximumInterval: Double = 14

    private var random: ThunderRandom

    init(seed: UInt64) {
        random = ThunderRandom(seed: seed)
    }

    /// Seconds until the next strike, in [6, 14).
    mutating func nextInterval() -> Double {
        random.range(Self.minimumInterval, Self.maximumInterval)
    }

    /// Seed for the next strike's channel and envelope.
    mutating func nextStrikeSeed() -> UInt64 {
        random.next()
    }
}
