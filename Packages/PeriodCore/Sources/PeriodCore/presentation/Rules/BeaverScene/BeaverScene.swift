import Foundation

/// The part of the day shown by the beaver mascot.
public enum BeaverTimeOfDay: String, Sendable, CaseIterable {
    case morning
    case afternoon
    case night

    /// Morning 05:00–11:59, afternoon 12:00–17:59, night 18:00–04:59.
    /// Hours outside 0–23 fall back to night.
    public static func at(hour: Int) -> BeaverTimeOfDay {
        switch hour {
        case 5..<12: .morning
        case 12..<18: .afternoon
        default: .night
        }
    }
}

/// Which beaver animation to show: the time of day, and whether it is a period day.
public struct BeaverScene: Equatable, Sendable {
    public let timeOfDay: BeaverTimeOfDay
    public let isPeriod: Bool

    public init(timeOfDay: BeaverTimeOfDay, isPeriod: Bool) {
        self.timeOfDay = timeOfDay
        self.isPeriod = isPeriod
    }

    /// Chooses the scene from the cycle status (nil when nothing is logged) and the local hour.
    public static func make(for status: CycleStatus?, hour: Int) -> BeaverScene {
        BeaverScene(
            timeOfDay: BeaverTimeOfDay.at(hour: hour),
            isPeriod: status?.phase == .menstrual
        )
    }

    /// Base name of the bundled Lottie file, e.g. `beaver-morning-period`.
    public var resourceName: String {
        "beaver-\(timeOfDay.rawValue)-\(isPeriod ? "period" : "regular")"
    }
}
