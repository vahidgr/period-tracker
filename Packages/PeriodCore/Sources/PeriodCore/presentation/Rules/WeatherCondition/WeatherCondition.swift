import Foundation

/// The weather shown for the cycle: sun or moon on non-period days, rain or thunderstorm on period days.
/// Day is 06:00–17:59 and night is 18:00–05:59 on the device clock, the same on every platform.
public enum WeatherCondition: String, Sendable, CaseIterable {
    case sunny
    case clearNight
    case rain
    case thunderstorm
    case noData

    /// First hour of day (inclusive).
    public static let dayStartHour = 6
    /// First hour of night (inclusive).
    public static let nightStartHour = 18

    /// True from 18:00 up to 05:59. Hours outside 0–23 count as night.
    public static func isNight(hour: Int) -> Bool {
        !(dayStartHour..<nightStartHour).contains(hour)
    }

    /// Chooses the weather from the cycle status (nil when nothing is logged) and the local hour.
    public static func make(for status: CycleStatus?, hour: Int) -> WeatherCondition {
        guard let status else { return .noData }
        let night = isNight(hour: hour)
        if status.phase == .menstrual {
            return night ? .thunderstorm : .rain
        }
        return night ? .clearNight : .sunny
    }

    /// The word shown with the weather, so the state never depends on colour alone.
    public var title: String {
        switch self {
        case .sunny: "Sunny"
        case .clearNight: "Clear night"
        case .rain: "Rain"
        case .thunderstorm: "Thunderstorm"
        case .noData: "No data"
        }
    }

    /// SF Symbol for the weather.
    public var symbolName: String {
        switch self {
        case .sunny: "sun.max.fill"
        case .clearNight: "moon.stars.fill"
        case .rain: "cloud.rain.fill"
        case .thunderstorm: "cloud.bolt.rain.fill"
        case .noData: "cloud.fill"
        }
    }
}
