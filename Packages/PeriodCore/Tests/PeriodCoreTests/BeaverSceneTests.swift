import Foundation
import Testing
@testable import PeriodCore

@Suite struct BeaverSceneTests {
    func status(_ phase: CyclePhase) -> CycleStatus {
        CycleStatus(
            cycleDay: 3,
            phase: phase,
            cycleLength: 28,
            nextPeriodStart: Date(timeIntervalSince1970: 0),
            daysUntilNextPeriod: 10
        )
    }

    @Test func timeOfDayBoundaries() {
        #expect(BeaverTimeOfDay.at(hour: 4) == .night)
        #expect(BeaverTimeOfDay.at(hour: 5) == .morning)
        #expect(BeaverTimeOfDay.at(hour: 11) == .morning)
        #expect(BeaverTimeOfDay.at(hour: 12) == .afternoon)
        #expect(BeaverTimeOfDay.at(hour: 17) == .afternoon)
        #expect(BeaverTimeOfDay.at(hour: 18) == .night)
        #expect(BeaverTimeOfDay.at(hour: 23) == .night)
    }

    @Test func outOfRangeHoursFallBackToNight() {
        #expect(BeaverTimeOfDay.at(hour: -1) == .night)
        #expect(BeaverTimeOfDay.at(hour: 24) == .night)
    }

    @Test func periodPhaseSelectsPeriodScene() {
        let scene = BeaverScene.make(for: status(.menstrual), hour: 9)
        #expect(scene == BeaverScene(timeOfDay: .morning, isPeriod: true))
        #expect(scene.resourceName == "beaver-morning-period")
    }

    @Test func nonPeriodPhasesSelectRegularScene() {
        for phase in [CyclePhase.follicular, .fertile, .luteal] {
            let scene = BeaverScene.make(for: status(phase), hour: 14)
            #expect(scene == BeaverScene(timeOfDay: .afternoon, isPeriod: false))
            #expect(scene.resourceName == "beaver-afternoon-regular")
        }
    }

    @Test func noLoggedDataSelectsRegularScene() {
        let scene = BeaverScene.make(for: nil, hour: 22)
        #expect(scene == BeaverScene(timeOfDay: .night, isPeriod: false))
        #expect(scene.resourceName == "beaver-night-regular")
    }

    @Test func everySceneHasABundledLottieFile() throws {
        for timeOfDay in BeaverTimeOfDay.allCases {
            for isPeriod in [false, true] {
                let name = BeaverScene(timeOfDay: timeOfDay, isPeriod: isPeriod).resourceName
                let url = try #require(
                    Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Beaver"),
                    "Missing bundled animation \(name)"
                )
                let data = try Data(contentsOf: url)
                let json = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
                #expect(json["fr"] as? Double == 30)
                #expect((json["op"] as? Double ?? 0) > 0)
            }
        }
    }

    @Test func unknownAnimationNameIsNotBundled() {
        #expect(Bundle.module.url(forResource: "beaver-dusk-regular", withExtension: "json", subdirectory: "Beaver") == nil)
    }
}
