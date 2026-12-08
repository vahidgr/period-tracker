import Foundation

public enum CyclePhase: String, Codable, Sendable, CaseIterable {
    case menstrual
    case follicular
    case fertile
    case luteal

    public var title: String {
        switch self {
        case .menstrual: "Period"
        case .follicular: "Follicular"
        case .fertile: "Fertile window"
        case .luteal: "Luteal"
        }
    }
}

/// A snapshot of where a given day sits in the estimated cycle.
public struct CycleStatus: Equatable, Sendable {
    /// 1-based day of the current cycle; day 1 is the logged period start.
    public let cycleDay: Int
    public let phase: CyclePhase
    public let cycleLength: Int
    public let nextPeriodStart: Date
    /// Negative when the expected period is late.
    public let daysUntilNextPeriod: Int

    public init(
        cycleDay: Int,
        phase: CyclePhase,
        cycleLength: Int,
        nextPeriodStart: Date,
        daysUntilNextPeriod: Int
    ) {
        self.cycleDay = cycleDay
        self.phase = phase
        self.cycleLength = cycleLength
        self.nextPeriodStart = nextPeriodStart
        self.daysUntilNextPeriod = daysUntilNextPeriod
    }
}
