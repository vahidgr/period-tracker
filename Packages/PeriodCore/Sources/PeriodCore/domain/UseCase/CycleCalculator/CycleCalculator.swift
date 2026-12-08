import Foundation

/// Pure cycle estimation. Estimates only; not a contraceptive or medical tool.
public enum CycleCalculator {
    public static let defaultCycleLength = 28
    public static let periodLength = 5
    public static let minimumCycleLength = 21
    public static let maximumCycleLength = 45
    /// Number of most recent cycles averaged for the estimate.
    public static let averagingWindow = 6
    /// Luteal phase length used to place ovulation (days before the next period).
    public static let lutealLength = 14

    /// Average of recent cycle lengths, clamped to a plausible range.
    /// Falls back to 28 days when fewer than two starts are logged.
    public static func cycleLength(for log: PeriodLog, calendar: Calendar) -> Int {
        let starts = log.starts
        guard starts.count >= 2 else { return defaultCycleLength }
        let intervals = zip(starts, starts.dropFirst()).map { previous, next in
            calendar.dateComponents([.day], from: previous, to: next).day ?? defaultCycleLength
        }
        let recent = intervals.suffix(averagingWindow)
        let average = Double(recent.reduce(0, +)) / Double(recent.count)
        let rounded = Int(average.rounded())
        return min(max(rounded, minimumCycleLength), maximumCycleLength)
    }

    /// Status for `day`, or `nil` when nothing has been logged yet
    /// or `day` is before the first logged start.
    public static func status(for log: PeriodLog, on day: Date, calendar: Calendar) -> CycleStatus? {
        let today = calendar.startOfDay(for: day)
        guard let lastStart = log.starts.last(where: { $0 <= today }) else { return nil }

        let length = cycleLength(for: log, calendar: calendar)
        let elapsed = calendar.dateComponents([.day], from: lastStart, to: today).day ?? 0
        let cycleDay = elapsed + 1
        let nextStart = calendar.date(byAdding: .day, value: length, to: lastStart) ?? lastStart
        let daysUntil = calendar.dateComponents([.day], from: today, to: nextStart).day ?? 0

        let ovulationDay = length - lutealLength
        let phase: CyclePhase
        if cycleDay <= periodLength {
            phase = .menstrual
        } else if cycleDay < ovulationDay - 5 {
            phase = .follicular
        } else if cycleDay <= ovulationDay + 1 {
            phase = .fertile
        } else {
            phase = .luteal
        }

        return CycleStatus(
            cycleDay: cycleDay,
            phase: phase,
            cycleLength: length,
            nextPeriodStart: nextStart,
            daysUntilNextPeriod: daysUntil
        )
    }
}
