import Foundation

/// The accent family for a cycle phase. Colors live in the view layer; this stays testable without SwiftUI.
public enum PhaseAccent: String, Sendable, CaseIterable {
    case rose
    case mint
    case sky
    case violet
}

/// Pure presentation rules shared by the app, the Watch app, and the widget.
public enum CyclePresentation {
    /// Fraction of the estimated cycle elapsed, clamped to 0...1. Day 1 is 0.
    public static func cycleProgress(for status: CycleStatus) -> Double {
        guard status.cycleLength > 0 else { return 0 }
        let fraction = Double(status.cycleDay - 1) / Double(status.cycleLength)
        return min(max(fraction, 0), 1)
    }

    /// The next-period sentence used by the app and the widget.
    public static func nextPeriodText(daysUntilNextPeriod days: Int) -> String {
        switch days {
        case ..<0: "Period \(-days) days late"
        case 0: "Period expected today"
        case 1: "Next period in 1 day"
        default: "Next period in \(days) days"
        }
    }

    /// The only text the Apple Watch shows over the sky: days since the period started (period days), days until the
    /// next period (other days), or days late. Nil when nothing is logged.
    public static func watchDayCountText(for status: CycleStatus?) -> String? {
        guard let status else { return nil }
        let days = status.daysUntilNextPeriod
        if days < 0 {
            return "\(dayPhrase(-days)) late"
        }
        if status.phase == .menstrual {
            return "\(dayPhrase(max(status.cycleDay - 1, 0))) since period"
        }
        return "\(dayPhrase(days)) until period"
    }

    private static func dayPhrase(_ count: Int) -> String {
        count == 1 ? "1 day" : "\(count) days"
    }

    /// The accent for each phase. Every phase has its own accent.
    public static func accent(for phase: CyclePhase) -> PhaseAccent {
        switch phase {
        case .menstrual: .rose
        case .follicular: .mint
        case .fertile: .sky
        case .luteal: .violet
        }
    }
}
