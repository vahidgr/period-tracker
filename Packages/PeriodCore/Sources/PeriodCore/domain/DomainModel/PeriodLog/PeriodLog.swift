import Foundation

/// The period start days the user has logged, oldest first.
/// Each entry is normalized to the start of its calendar day.
public struct PeriodLog: Codable, Equatable, Sendable {
    public private(set) var starts: [Date]

    public init(starts: [Date] = []) {
        self.starts = Array(Set(starts)).sorted()
    }

    /// Logs a period start for the calendar day containing `date`.
    /// Returns `false` when that day is already logged.
    @discardableResult
    public mutating func logStart(on date: Date, calendar: Calendar) -> Bool {
        let day = calendar.startOfDay(for: date)
        guard !starts.contains(day) else { return false }
        starts.append(day)
        starts.sort()
        return true
    }

    /// Removes the most recent logged start and returns it.
    @discardableResult
    public mutating func removeLatestStart() -> Date? {
        starts.popLast()
    }
}
