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

    /// Status for the scene. `live` keeps the logged status.
    public func status(live: CycleStatus?, now: Date, calendar: Calendar) -> CycleStatus? {
        let day = calendar.startOfDay(for: now)
        func fake(cycleDay: Int, phase: CyclePhase, daysUntil: Int) -> CycleStatus {
            CycleStatus(
                cycleDay: cycleDay,
                phase: phase,
                cycleLength: 28,
                nextPeriodStart: calendar.date(byAdding: .day, value: daysUntil, to: day) ?? day,
                daysUntilNextPeriod: daysUntil
            )
        }
        switch cycle {
        case .live: return live
        case .period: return fake(cycleDay: 2, phase: .menstrual, daysUntil: 26)
        case .noPeriod: return fake(cycleDay: 12, phase: .follicular, daysUntil: 16)
        case .late: return fake(cycleDay: 28, phase: .luteal, daysUntil: -3)
        case .noData: return nil
        }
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

#if !os(watchOS)
/// The toolbar that sets the override. Shown on iPhone, iPad, and Mac; Apple Watch has no toolbar.
struct DevSceneToolbarContent: ToolbarContent {
    @Binding var override: DevSceneOverride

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
                Picker("Cycle", selection: $override.cycle) {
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
            Button("Reset") { override = DevSceneOverride() }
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
