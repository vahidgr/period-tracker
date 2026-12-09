import Foundation

/// What the period-only sky shows: a rain or thunderstorm scene and the day number. Built by `PeriodSkyRule`.
public struct PeriodSkyContent: Equatable, Sendable {
    /// Always `.rain` (day) or `.thunderstorm` (night).
    public let condition: WeatherCondition
    public let isNight: Bool
    /// 1-based cycle day, 1...5. Day 1 is the logged period start.
    public let dayNumber: Int

    public init(condition: WeatherCondition, isNight: Bool, dayNumber: Int) {
        self.condition = condition
        self.isNight = isNight
        self.dayNumber = dayNumber
    }

    /// The line shown with the scene, e.g. "Day 3".
    public var title: String {
        "Day \(dayNumber)"
    }
}
