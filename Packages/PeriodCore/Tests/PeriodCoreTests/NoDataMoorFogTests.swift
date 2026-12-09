import Foundation
import Testing
@testable import PeriodCore

private func near(_ value: Double, _ target: Double, tolerance: Double = 1e-6) -> Bool {
    abs(value - target) <= tolerance
}

@Suite struct NoDataMoorFogTests {
    @Test func edgeWorkedExampleE2MatchesTheSpec() {
        // math-A E2: F2 at u = 0.5 and t = 15.25 s on the 393 × 852 frame.
        let frame = NoDataMoorFrame(width: 393, height: 852)
        let spec = NoDataMoorFog.spec(.f2)
        let travel = spec.speed * 15.25
        let edge = NoDataMoorFog.edge(spec, xi: frame.xi(u: 0.5), travel: travel)
        #expect(near(edge, 0.750690, tolerance: 1e-6))
        #expect(near(edge * frame.height, 639.59, tolerance: 0.01))

        let beta = NoDataMoorMotion.modulation(depth: 0.12, period: spec.period, phase: 0, time: 15.25)
        #expect(near(beta, 1.12, tolerance: 1e-9))
        let target = NoDataMoorFog.targetAlpha(
            peak: spec.dayPeak, beta: beta, depth: 0.766 - edge, bandDepth: spec.depth
        )
        #expect(near(target, 0.196302, tolerance: 1e-5))
        let discrete = NoDataMoorFog.discretisedAlpha(
            peak: spec.dayPeak, beta: beta, depth: 0.766 - edge, bandDepth: spec.depth
        )
        #expect(abs(discrete - target) <= 0.094 * spec.dayPeak + 1e-9)
    }

    @Test func topEdgeStaysWithinNineThousandthsOfTheTop() {
        for bank in NoDataMoorFog.Bank.allCases {
            let spec = NoDataMoorFog.spec(bank)
            for step in 0...500 {
                let xi = -1 + 2 * Double(step) / 500
                let edge = NoDataMoorFog.edge(spec, xi: xi, travel: 0.37 * Double(step) / 500)
                #expect(edge >= spec.top - 0.009 - 1e-12)
                #expect(edge <= spec.top + 0.009 + 1e-12)
            }
        }
    }

    @Test func discretisedLevelsStackToTheLevelAlpha() {
        let peak = 0.34
        let beta = 1.12
        var stacked = 0.0
        #expect(near(NoDataMoorFog.regionAlpha(peak: peak, beta: beta, level: 1),
                     NoDataMoorFog.levelAlpha(peak: peak, beta: beta, level: 1), tolerance: 1e-12))
        for level in 1...NoDataMoorFog.levels {
            let region = NoDataMoorFog.regionAlpha(peak: peak, beta: beta, level: level)
            stacked = 1 - (1 - stacked) * (1 - region)
            #expect(near(stacked, NoDataMoorFog.levelAlpha(peak: peak, beta: beta, level: level), tolerance: 1e-12))
        }
    }

    @Test func discretisationErrorStaysWithinTheStatedBound() {
        let spec = NoDataMoorFog.spec(.f3)
        for step in 0...400 {
            let depth = spec.depth * Double(step) / 400
            let target = NoDataMoorFog.targetAlpha(peak: spec.nightPeak, beta: 1, depth: depth, bandDepth: spec.depth)
            let discrete = NoDataMoorFog.discretisedAlpha(peak: spec.nightPeak, beta: 1, depth: depth, bandDepth: spec.depth)
            #expect(abs(discrete - target) <= 0.094 * spec.nightPeak + 1e-9)
        }
    }

    @Test func wispsMatchTheFirstStreamDrawsAndCountIsNine() {
        let wisps = NoDataMoorFog.wisps()
        #expect(wisps.count == 9)
        #expect(wisps.map(\.bank) == [.f3, .f3, .f3, .f2, .f2, .f2, .f1, .f1, .f1])
        let first = wisps[0]
        let spec = NoDataMoorFog.spec(.f3)
        #expect(near(first.u0, 0.897595, tolerance: 1e-6))
        #expect(near(first.lengthRatio, 0.859450, tolerance: 1e-6))
        #expect(near(first.thicknessRatio, 0.017686, tolerance: 1e-6))
        let c = ((first.centreV - spec.top) / spec.depth - 0.5) * 2
        #expect(near(c, 0.989203, tolerance: 1e-5))
    }

    @Test func wispsSitBelowTheRidgeBehindThem() {
        let behind: [NoDataMoorFog.Bank: NoDataMoorTerrain.RidgeID] = [.f3: .r4, .f2: .r3, .f1: .r2]
        for wisp in NoDataMoorFog.wisps() {
            let spec = NoDataMoorFog.spec(wisp.bank)
            #expect(wisp.topV >= spec.top + 0.5 * spec.depth - 0.010 - 1e-12)
            #expect(wisp.topV >= NoDataMoorTerrain.ridge(behind[wisp.bank]!).maxCrestV)
            #expect(wisp.lengthRatio >= 0.4 && wisp.lengthRatio <= 0.9)
            #expect(wisp.thicknessRatio >= 0.012 && wisp.thicknessRatio <= 0.020)
        }
    }

    @Test func groundWispsMatchTheSecondStreamDraws() {
        let ground = NoDataMoorFog.groundWisps()
        #expect(ground.count == 2)
        #expect(near(ground[0].u0, 0.353834, tolerance: 1e-6))
        #expect(near(ground[1].u0, 0.529744, tolerance: 1e-6))
        #expect(ground.map(\.centreV) == [0.92, 0.96])
    }

    @Test func driftCentreWrapsWithPeriodWidthPlusLength() {
        let length = 300.0
        let width = 393.0
        let base = NoDataMoorFog.driftCentreX(u0: 0.3, length: length, width: width, drift: 40)
        let wrapped = NoDataMoorFog.driftCentreX(u0: 0.3, length: length, width: width, drift: 40 + width + length)
        #expect(near(base, wrapped, tolerance: 1e-9))
        for step in 0...200 {
            let x = NoDataMoorFog.driftCentreX(u0: 0.9, length: length, width: width, drift: Double(step) * 5)
            #expect(x >= -length / 2 - 1e-9)
            #expect(x < width + length / 2)
        }
        #expect(NoDataMoorFog.driftCentreX(u0: 0.5, length: 0, width: 0, drift: 10) == 0)
    }

    @Test func softProfileMatchesItsStops() {
        for stop in NoDataMoorFog.softProfileStops {
            #expect(abs(NoDataMoorFog.softProfile(stop.location) - stop.factor) <= 0.002)
        }
    }

    @Test func regionAlphaIsZeroWhereTheStackWouldExceedOne() {
        // With peak 2, level 7 is about 1.91, so the remaining headroom is negative and the guard returns 0.
        #expect(NoDataMoorFog.regionAlpha(peak: 2, beta: 1, level: 8) == 0)
    }

    @Test func sadPathsClampAndIgnoreBadInput() {
        #expect(NoDataMoorFog.discretisedAlpha(peak: 0.3, beta: 1, depth: 0.01, bandDepth: 0) == 0)
        #expect(NoDataMoorFog.levelAlpha(peak: 0.3, beta: 1, level: -4) == 0)
        #expect(NoDataMoorFog.levelAlpha(peak: 0.3, beta: 1, level: 99)
            == NoDataMoorFog.levelAlpha(peak: 0.3, beta: 1, level: NoDataMoorFog.levels))
        #expect(NoDataMoorFog.discretisedAlpha(peak: 0.3, beta: 1, depth: .nan, bandDepth: 0.03).isFinite)
        #expect(NoDataMoorFog.driftCentreX(u0: .nan, length: 10, width: 10, drift: .infinity).isFinite)
    }
}
