import Foundation
import Testing
@testable import PeriodCore

@Suite struct ForecastStarFieldTests {
    @Test func countAtTheReferenceCanvasIsTwentyTwo() {
        #expect(ForecastStarField.count(width: 393, height: 852) == 22)
        #expect(ForecastStarField.count(width: 1366, height: 1024) == 92)
    }

    @Test func degenerateCanvasHasNoStarsAndCountIsCapped() {
        #expect(ForecastStarField.count(width: 0, height: 852) == 0)
        #expect(ForecastStarField.count(width: -10, height: 852) == 0)
        #expect(ForecastStarField.count(width: .nan, height: 852) == 0)
        #expect(ForecastStarField.count(width: 1e9, height: 1e9) == ForecastStarField.maximumCount)
        #expect(ForecastStarField.stars(count: -3).isEmpty)
    }

    @Test func sameSeedGivesIdenticalStars() {
        #expect(ForecastStarField.stars(count: 22) == ForecastStarField.stars(count: 22))
        #expect(ForecastStarField.stars(count: 22, seed: 1) != ForecastStarField.stars(count: 22, seed: 2))
    }

    @Test func firstStarMatchesTheWorkedVector() {
        // math-A §6: star 0 = (u, v, radius, α₀, P, φ).
        let star = ForecastStarField.stars(count: 1)[0]
        #expect(abs(star.u - 0.845154) < 1e-5)
        #expect(abs(star.v - 0.032245) < 1e-5)
        #expect(abs(star.radius - 0.968160) < 1e-5)
        #expect(abs(star.baseAlpha - 0.408289) < 1e-5)
        #expect(abs(star.period - 3.015852) < 1e-5)
        #expect(abs(star.phase - 1.317143) < 1e-5)
    }

    @Test func everyStarIsAboveTheFieldBottom() {
        for star in ForecastStarField.stars(count: 1000) {
            #expect(star.v >= 0 && star.v < ForecastStarField.fieldBottom)
            #expect(star.radius >= 0.6 && star.radius <= 1.2)
            #expect(star.baseAlpha >= 0.25 && star.baseAlpha <= 0.55)
        }
    }

    @Test func smallerCanvasShowsAPrefixOfTheSameField() {
        let full = ForecastStarField.stars(count: 22)
        #expect(Array(full.prefix(10)) == ForecastStarField.stars(count: 10))
    }

    @Test func frozenAlphaIsBaseAndTwinkleAtZeroIsOnePlusSinPhi() {
        let star = ForecastStarField.stars(count: 1)[0]
        #expect(ForecastStarField.alpha(of: star, time: nil) == star.baseAlpha)
        let expected = star.baseAlpha * (1 + 0.15 * sin(star.phase))
        #expect(abs(ForecastStarField.alpha(of: star, time: 0) - expected) < 1e-12)
    }
}
