#if DEBUG
import Foundation
import Testing
@testable import PeriodCore

@Suite struct DevSceneOverrideTests {
    let calendar = Calendar(identifier: .gregorian)
    var now: Date { calendar.date(from: DateComponents(year: 2026, month: 1, day: 5, hour: 10))! }

    @Test func liveOverrideKeepsDeviceValues() {
        let live = CycleStatus(cycleDay: 3, phase: .luteal, cycleLength: 28,
                               nextPeriodStart: now, daysUntilNextPeriod: 9)
        let override = DevSceneOverride()
        #expect(override.hour(live: 14) == 14)
        #expect(override.status(live: live, now: now, calendar: calendar) == live)
        #expect(override.isLoggedToday(live: true) == true)
        #expect(override.isLoggedToday(live: false) == false)
        #expect(override.errorMessage(live: "Could not save. Try again.") == "Could not save. Try again.")
    }

    @Test func dayAndNightUseFixedHours() {
        #expect(DevSceneOverride(time: .day).hour(live: 2) == 12)
        #expect(!WeatherCondition.isNight(hour: DevSceneOverride(time: .day).hour(live: 2)))
        #expect(WeatherCondition.isNight(hour: DevSceneOverride(time: .night).hour(live: 14)))
    }

    @Test func cycleOverridesProduceEveryStatusKind() {
        let period = DevSceneOverride(cycle: .period).status(live: nil, now: now, calendar: calendar)
        #expect(period?.cycleDay == 2)
        #expect(period?.phase == .menstrual)
        #expect(period?.daysUntilNextPeriod == 27)
        let noPeriod = DevSceneOverride(cycle: .noPeriod).status(live: nil, now: now, calendar: calendar)
        #expect(noPeriod?.cycleDay == 12)
        #expect(noPeriod?.phase == .follicular)
        #expect(noPeriod?.daysUntilNextPeriod == 23)
        let late = DevSceneOverride(cycle: .late).status(live: nil, now: now, calendar: calendar)
        #expect(late?.cycleDay == 28)
        #expect(late?.daysUntilNextPeriod == -3)
        #expect(DevSceneOverride(cycle: .noData).status(live: period, now: now, calendar: calendar) == nil)
    }

    @Test func noticeOverridesReplaceMessagesAndButtonState() {
        #expect(DevSceneOverride(notice: .loggedToday).isLoggedToday(live: false))
        #expect(DevSceneOverride(notice: .saveError).errorMessage(live: nil) == "Could not save. Try again.")
        #expect(DevSceneOverride(notice: .loadError).errorMessage(live: nil) == "Could not read saved data.")
        #expect(DevSceneOverride(notice: .normal).errorMessage(live: nil) == nil)
    }

    @Test func everyCombinationYieldsAWeatherCondition() {
        for time in DevSceneOverride.Time.allCases {
            for cycle in DevSceneOverride.Cycle.allCases {
                let scene = DevSceneOverride(time: time, cycle: cycle)
                let status = scene.status(live: nil, now: now, calendar: calendar)
                let condition = WeatherCondition.make(for: status, hour: scene.hour(live: 10))
                #expect(!condition.title.isEmpty)
            }
        }
    }
}
#endif
