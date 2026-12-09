import Foundation
import Testing
@testable import PeriodCore

private func near(_ value: Double, _ target: Double, tolerance: Double = 1e-9) -> Bool {
    abs(value - target) <= tolerance
}

@Suite struct NoDataMoorMotionTests {
    private let frame = NoDataMoorFrame(width: 393, height: 852)

    @Test func frozenFrameIsIdenticalOnEveryCall() {
        let first = NoDataMoorMotion.snapshot(time: nil, frame: frame)
        let second = NoDataMoorMotion.snapshot(time: nil, frame: frame)
        #expect(first == second)
    }

    @Test func timeZeroMatchesTheFrozenValues() {
        let frozen = NoDataMoorMotion.snapshot(time: nil, frame: frame)
        let zero = NoDataMoorMotion.snapshot(time: 0, frame: frame)
        #expect(zero == frozen)
        #expect(zero.deckOffset == 0)
        #expect(zero.catsPaw.alpha == 0)
        for bank in NoDataMoorFog.Bank.allCases {
            #expect(zero.fog[bank] == NoDataMoorMotion.FogState(travel: 0, beta: 1))
        }
        #expect(zero.ground == NoDataMoorMotion.FogState(travel: 0, beta: 1))
    }

    @Test func liveFogTravelIsSpeedTimesTime() {
        let snapshot = NoDataMoorMotion.snapshot(time: 100, frame: frame)
        #expect(near(snapshot.fog[.f3]?.travel ?? -1, 0.18))
        #expect(near(snapshot.fog[.f1]?.travel ?? -1, 0.41))
        #expect(near(snapshot.ground.travel, 0.59))
    }

    @Test func breathingStaysWithinTwelvePercent() {
        for step in 0...600 {
            let t = Double(step) * 0.7
            let snapshot = NoDataMoorMotion.snapshot(time: t, frame: frame)
            for bank in NoDataMoorFog.Bank.allCases {
                let beta = snapshot.fog[bank]?.beta ?? 0
                #expect(beta >= 0.88 - 1e-12 && beta <= 1.12 + 1e-12)
            }
        }
    }

    @Test func catsPawCrossesOnlyInTheFirst14SecondsOfEach40() {
        #expect(NoDataMoorMotion.catsPaw(time: 0).alpha == 0)
        let mid = NoDataMoorMotion.catsPaw(time: 7)
        #expect(near(mid.progress, 0.5))
        #expect(near(mid.alpha, 0.5))
        #expect(near(NoDataMoorMotion.catsPaw(time: 47).alpha, mid.alpha, tolerance: 1e-9))
        #expect(NoDataMoorMotion.catsPaw(time: 20).alpha == 0)
        #expect(NoDataMoorMotion.catsPaw(time: nil).alpha == 0)
        #expect(NoDataMoorMotion.catsPaw(time: .nan).alpha == 0)
    }

    @Test func travelledPhaseEqualsTheDirectPhaseModuloTwoPi() {
        for step in 0...50 {
            let xi = Double(step) * 0.017
            let travel = Double(step) * 0.9123
            let wavelength = 0.55
            let direct = 2 * Double.pi * (xi - travel) / wavelength
            let reduced = NoDataMoorMotion.travelledPhase(position: xi, travel: travel, wavelength: wavelength)
            #expect(near(sin(reduced), sin(direct), tolerance: 1e-9))
        }
    }

    @Test func modulationIsOneWhenFrozenOrNonFinite() {
        #expect(NoDataMoorMotion.modulation(depth: 0.15, period: 4, phase: 1, time: nil) == 1)
        #expect(NoDataMoorMotion.modulation(depth: 0.15, period: 4, phase: 1, time: .nan) == 1)
        #expect(NoDataMoorMotion.modulation(depth: 0.15, period: 0, phase: 1, time: 3) == 1)
        #expect(NoDataMoorMotion.snapshot(time: .infinity, frame: frame) == NoDataMoorMotion.snapshot(time: nil, frame: frame))
    }
}
