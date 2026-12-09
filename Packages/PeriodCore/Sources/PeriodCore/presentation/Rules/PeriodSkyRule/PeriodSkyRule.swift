import Foundation

/// The period-only sky rule for widgets and the watch. Only period days (`menstrual`) show content: rain by day,
/// thunderstorm by night. Every other phase, and no logged data, shows nothing.
public enum PeriodSkyRule {
    /// Content for the cycle status at the local hour, or `nil` when the sky should show nothing.
    public static func content(for status: CycleStatus?, hour: Int) -> PeriodSkyContent? {
        guard let status, status.phase == .menstrual else { return nil }
        // A late period takes precedence over the phase in `WeatherCondition`. A period day is never late, so this
        // is defensive only.
        guard status.daysUntilNextPeriod >= 0 else { return nil }
        return PeriodSkyContent(
            condition: WeatherCondition.make(for: status, hour: hour),
            isNight: WeatherCondition.isNight(hour: hour),
            dayNumber: status.cycleDay
        )
    }
}
