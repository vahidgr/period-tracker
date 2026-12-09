import CoreGraphics
import Foundation
import Testing
@testable import PeriodCore

@Suite struct PeriodSkyMotionTests {
    private let start = Date(timeIntervalSinceReferenceDate: 0)
    private let size = CGSize(width: 320, height: 200)

    private func frames(
        _ condition: WeatherCondition = .rain,
        size: CGSize? = nil,
        rate: Double = 30,
        duration: Double = 1,
        observability: RecordingObservabilityService = RecordingObservabilityService()
    ) -> [PeriodSkyFrame] {
        PeriodSkyMotion.frames(
            condition: condition,
            start: start,
            size: size ?? self.size,
            isDesktop: false,
            frameRate: rate,
            duration: duration,
            observability: observability
        )
    }

    @Test func rainLoopHasOneFramePerTickAtTheRate() {
        let loop = frames(rate: 30, duration: 2)

        #expect(loop.count == 60)
        #expect(loop.first?.date == start)
        let spacing = loop[1].date.timeIntervalSince(loop[0].date)
        #expect(abs(spacing - 1.0 / 30) < 1e-9)
    }

    @Test func framesMoveTheRain() {
        let loop = frames(duration: 1)

        #expect(loop.first?.rain != loop.last?.rain)
    }

    @Test func sameInputsGiveTheSameLoop() {
        #expect(frames(duration: 1) == frames(duration: 1))
    }

    @Test func thunderstormLoopCarriesHeavierRainThanRain() throws {
        let rain = try #require(frames(.rain, duration: 1).last)
        let storm = try #require(frames(.thunderstorm, duration: 1).last)

        #expect(storm.rain.streaks.count > rain.rain.streaks.count)
    }

    @Test func conditionsWithoutARainSceneGiveNoLoop() {
        let observability = RecordingObservabilityService()
        for condition in [WeatherCondition.sunny, .clearNight, .redSky, .redSkyNight, .noData] {
            #expect(frames(condition, observability: observability).isEmpty)
        }
        #expect(observability.events.isEmpty)
    }

    @Test func emptySizeGivesNoLoopAndIsLogged() {
        let observability = RecordingObservabilityService()

        #expect(frames(size: .zero, observability: observability).isEmpty)
        #expect(observability.events == ["periodSkyMotion.frames.emptySize"])
    }

    @Test func nonFiniteOrNonPositiveRateGivesNoLoopAndIsLogged() {
        let observability = RecordingObservabilityService()

        #expect(frames(rate: 0, observability: observability).isEmpty)
        #expect(frames(rate: .nan, observability: observability).isEmpty)
        #expect(observability.events == [
            "periodSkyMotion.frames.invalidRate",
            "periodSkyMotion.frames.invalidRate",
        ])
    }

    @Test func rateAboveTheSimulationStepGivesNoLoopAndIsLogged() {
        let observability = RecordingObservabilityService()

        #expect(frames(rate: 10, observability: observability).isEmpty)
        #expect(observability.events == ["periodSkyMotion.frames.frameRateTooLow"])
    }

    @Test func nonPositiveDurationGivesNoLoopAndIsLogged() {
        let observability = RecordingObservabilityService()

        #expect(frames(duration: 0, observability: observability).isEmpty)
        #expect(frames(duration: -1, observability: observability).isEmpty)
        #expect(observability.events == [
            "periodSkyMotion.frames.invalidDuration",
            "periodSkyMotion.frames.invalidDuration",
        ])
    }

    @Test func loopEndIsSixSecondsLaterAwayFromBoundaries() {
        let calendar = utcCalendar()
        let now = date(hour: 12, minute: 0, second: 0, calendar: calendar)

        #expect(PeriodSkyMotion.loopEnd(from: now, calendar: calendar) == now.addingTimeInterval(6))
    }

    @Test func loopEndStopsAtTheNextSixOClockBoundary() {
        let calendar = utcCalendar()
        let now = date(hour: 5, minute: 59, second: 58, calendar: calendar)
        let boundary = date(hour: 6, minute: 0, second: 0, calendar: calendar)

        #expect(PeriodSkyMotion.loopEnd(from: now, calendar: calendar) == boundary)
    }

    @Test func loopEndStopsAtMidnightAndEighteenOClock() {
        let calendar = utcCalendar()
        let beforeEighteen = date(hour: 17, minute: 59, second: 59, calendar: calendar)
        let beforeMidnight = date(hour: 23, minute: 59, second: 59, calendar: calendar)

        #expect(PeriodSkyMotion.loopEnd(from: beforeEighteen, calendar: calendar)
            == date(hour: 18, minute: 0, second: 0, calendar: calendar))
        #expect(PeriodSkyMotion.loopEnd(from: beforeMidnight, calendar: calendar)
            == date(hour: 0, minute: 0, second: 0, calendar: calendar).addingTimeInterval(86_400))
    }

    private func utcCalendar() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func date(hour: Int, minute: Int, second: Int, calendar: Calendar) -> Date {
        calendar.date(from: DateComponents(
            year: 2026, month: 12, day: 9, hour: hour, minute: minute, second: second
        ))!
    }
}
