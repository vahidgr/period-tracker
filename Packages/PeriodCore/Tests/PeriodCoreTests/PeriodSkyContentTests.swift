import SwiftUI
import Testing
@testable import PeriodCore

@Suite struct PeriodSkyContentTests {
    @Test func titleReadsDayNumber() {
        let content = PeriodSkyContent(condition: .rain, isNight: false, dayNumber: 3)
        #expect(content.title == "Day 3")
    }

    @Test func titleCoversEveryPeriodDay() {
        for day in 1...5 {
            let content = PeriodSkyContent(condition: .thunderstorm, isNight: true, dayNumber: day)
            #expect(content.title == "Day \(day)")
        }
    }

    @Test func titleDoesNotDependOnCondition() {
        let day = PeriodSkyContent(condition: .rain, isNight: false, dayNumber: 2)
        let night = PeriodSkyContent(condition: .thunderstorm, isNight: true, dayNumber: 2)
        #expect(day.title == night.title)
    }
}

@Suite @MainActor struct PeriodSkyTitleTests {
    /// The shared title renders on every target, so it must produce pixels for each period day.
    @Test func titleRendersForEveryPeriodDay() throws {
        for day in 1...5 {
            let content = PeriodSkyContent(condition: .rain, isNight: false, dayNumber: day)
            let renderer = ImageRenderer(content: PeriodSkyTitle(content: content))
            _ = try #require(renderer.cgImage)
        }
    }
}
