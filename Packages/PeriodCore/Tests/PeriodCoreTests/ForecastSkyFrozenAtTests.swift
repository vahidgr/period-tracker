import Foundation
import Testing
@testable import PeriodCore

/// Always-On (Apple Watch) freezes the sky to one static frame. Outside Always-On the sky stays live.
@Suite struct ForecastSkyFrozenAtTests {
    let date = Date(timeIntervalSince1970: 1_767_225_600)

    @Test func alwaysOnFreezesTheSkyAtTheGivenDate() {
        #expect(ForecastSky.frozenAt(alwaysOn: true, date: date) == date)
    }

    @Test func notAlwaysOnKeepsTheSkyLive() {
        #expect(ForecastSky.frozenAt(alwaysOn: false, date: date) == nil)
    }
}
