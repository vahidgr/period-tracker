#if DEBUG
import Foundation

/// The log a DEBUG cycle pick writes. Each shape is a list of period starts whose computed status is the one named.
enum DevCycleFixture {
    /// The log for `cycle`, or `nil` for `.live` (which writes nothing). `.noData` is an empty log.
    static func log(for cycle: DevSceneOverride.Cycle, now: Date, calendar: Calendar) -> PeriodLog? {
        let shape: (cycleDay: Int, cycleLength: Int)
        switch cycle {
        case .live:
            return nil
        case .noData:
            return PeriodLog()
        case .period:
            shape = (cycleDay: 2, cycleLength: 28)
        case .noPeriod:
            // Cycle day 12 is follicular only in a cycle of 32 days or more (ovulation at length minus 14).
            shape = (cycleDay: 12, cycleLength: 34)
        case .late:
            // Expected start is 3 days past: cycle length minus (cycle day minus 1) is -3.
            shape = (cycleDay: 28, cycleLength: 24)
        }
        let today = calendar.startOfDay(for: now)
        let lastStart = calendar.date(byAdding: .day, value: -(shape.cycleDay - 1), to: today) ?? today
        let previousStart = calendar.date(byAdding: .day, value: -shape.cycleLength, to: lastStart) ?? lastStart
        return PeriodLog(starts: [previousStart, lastStart])
    }
}
#endif
