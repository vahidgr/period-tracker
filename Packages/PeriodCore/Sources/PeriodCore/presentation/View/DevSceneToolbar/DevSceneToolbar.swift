#if DEBUG
import Foundation
import SwiftUI

/// Development-only overrides that let the designer or engineer see every screen state on demand.
/// Overrides change what is shown, never the saved log. Compiled into DEBUG builds only.
public struct DevSceneOverride: Equatable, Sendable {
    public enum Time: String, CaseIterable, Sendable {
        case live, day, night
        /// Hour used for this time of day. `live` keeps the device clock.
        var fixedHour: Int? {
            switch self {
            case .live: nil
            case .day: 12
            case .night: 23
            }
        }
    }

    public enum Cycle: String, CaseIterable, Sendable {
        case live, period, noPeriod, late, noData
    }

    public enum Notice: String, CaseIterable, Sendable {
        case normal, loggedToday, saveError, loadError
    }

    public var time: Time = .live
    public var cycle: Cycle = .live
    public var notice: Notice = .normal

    public init(time: Time = .live, cycle: Cycle = .live, notice: Notice = .normal) {
        self.time = time
        self.cycle = cycle
        self.notice = notice
    }

    /// Hour for the scene: the fixed hour when overridden, otherwise the live hour.
    public func hour(live: Int) -> Int {
        time.fixedHour ?? live
    }

    /// Status for the scene. `live` keeps the logged status. Any other cycle pick shows the status that
    /// `CycleCalculator` computes for the log that pick writes, so the screen and the saved log always agree.
    public func status(live: CycleStatus?, now: Date, calendar: Calendar) -> CycleStatus? {
        guard let log = DevCycleFixture.log(for: cycle, now: now, calendar: calendar) else { return live }
        return CycleCalculator.status(for: log, on: now, calendar: calendar)
    }

    /// Whether the primary button shows as logged today.
    public func isLoggedToday(live: Bool) -> Bool {
        notice == .loggedToday ? true : live
    }

    /// Error line for the scene, or the live error.
    public func errorMessage(live: String?) -> String? {
        switch notice {
        case .normal, .loggedToday: live
        case .saveError: "Could not save. Try again."
        case .loadError: "Could not read saved data."
        }
    }
}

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

#if !os(watchOS)
/// The toolbar that sets the override. Shown on iPhone, iPad, and Mac; Apple Watch has no toolbar.
struct DevSceneToolbarContent: ToolbarContent {
    @Binding var override: DevSceneOverride
    /// Called when the Cycle picker changes. Writes the pick's log, or restores the saved log for Live.
    var onCycle: (DevSceneOverride.Cycle) -> Void
    /// Called once per Reset to restore a log left over from an earlier cycle pick.
    var onReset: () -> Void

    /// Cycle selection that also calls `onCycle`. Reset does not use this binding, so each user action restores once.
    private var cycleSelection: Binding<DevSceneOverride.Cycle> {
        let binding = $override
        return Binding(
            get: { binding.wrappedValue.cycle },
            set: { newValue in
                binding.wrappedValue.cycle = newValue
                onCycle(newValue)
            }
        )
    }

    var body: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            Menu {
                Picker("Time", selection: $override.time) {
                    ForEach(DevSceneOverride.Time.allCases, id: \.self) { Text($0.label).tag($0) }
                }
            } label: {
                Label("Time: \(override.time.label)", systemImage: "clock")
            }
            Menu {
                Picker("Cycle", selection: cycleSelection) {
                    ForEach(DevSceneOverride.Cycle.allCases, id: \.self) { Text($0.label).tag($0) }
                }
            } label: {
                Label("Cycle: \(override.cycle.label)", systemImage: "drop")
            }
            Menu {
                Picker("State", selection: $override.notice) {
                    ForEach(DevSceneOverride.Notice.allCases, id: \.self) { Text($0.label).tag($0) }
                }
            } label: {
                Label("State: \(override.notice.label)", systemImage: "exclamationmark.bubble")
            }
            Button("Reset") {
                override = DevSceneOverride()
                onReset()
            }
        }
    }
}

private extension DevSceneOverride.Time {
    var label: String {
        switch self {
        case .live: "Live"
        case .day: "Day"
        case .night: "Night"
        }
    }
}

private extension DevSceneOverride.Cycle {
    var label: String {
        switch self {
        case .live: "Live"
        case .period: "Period"
        case .noPeriod: "No period"
        case .late: "Late"
        case .noData: "No data"
        }
    }
}

private extension DevSceneOverride.Notice {
    var label: String {
        switch self {
        case .normal: "Normal"
        case .loggedToday: "Logged today"
        case .saveError: "Save error"
        case .loadError: "Load error"
        }
    }
}
#endif
#endif
