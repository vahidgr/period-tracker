import Foundation
import Testing
@testable import PeriodCore

@Suite struct SandWindTests {
    @Test func grainCountIsBoundedAtTheMaximum() {
        #expect(SandWind(count: 10_000, seed: 1).grains.count == SandWind.maximumGrainCount)
        #expect(SandWind.standard.grains.count == SandWind.maximumGrainCount)
        #expect(SandWind(count: -5, seed: 1).grains.isEmpty)
        #expect(SandWind(count: 40, seed: 1).grains.count == 40)
    }

    @Test func sameSeedGivesTheSameLayout() {
        let first = SandWind(count: 50, seed: 42)
        let second = SandWind(count: 50, seed: 42)
        let other = SandWind(count: 50, seed: 43)
        #expect(first.grains == second.grains)
        #expect(first.grains != other.grains)
    }

    @Test func gustStaysWithinUnitRange() {
        let wind = SandWind(count: 0, seed: 7)
        for time in Array(stride(from: -30.0, through: 60.0, by: 0.25)) {
            let gust = wind.gust(at: time)
            #expect(gust >= 0 && gust <= 1)
        }
    }

    @Test func gustRepeatsEveryPeriodAndSwellsOncePerPeriod() {
        let wind = SandWind(count: 0, seed: 7, gustPeriod: 10)
        for time in Array(stride(from: 0.0, to: 25.0, by: 0.5)) {
            #expect(abs(wind.gust(at: time) - wind.gust(at: time + 10)) < 1e-9)
        }
        let cycle = Array(stride(from: 0.0, to: 10.0, by: 0.01)).map { wind.gust(at: $0) }
        #expect((cycle.max() ?? 0) > 0.7)
        #expect((cycle.min() ?? 1) < 0.3)
    }

    @Test func gustPeriodIsClampedToEightToTwelveSeconds() {
        #expect(SandWind(count: 0, seed: 1, gustPeriod: 3).gustPeriod == 8)
        #expect(SandWind(count: 0, seed: 1, gustPeriod: 30).gustPeriod == 12)
        #expect(SandWind(count: 0, seed: 1, gustPeriod: 9).gustPeriod == 9)
        #expect(SandWind(count: 0, seed: 1, gustPeriod: .nan).gustPeriod == SandWind.defaultGustPeriod)
        #expect(SandWind.standard.gustPeriod >= 8 && SandWind.standard.gustPeriod <= 12)
    }

    @Test func grainsWrapInsideTheBoxAtAnyTime() {
        let wind = SandWind(count: 60, seed: 9)
        let width = 390.0
        let height = 500.0
        for time in Array(stride(from: -20.0, through: 120.0, by: 0.7)) {
            for grain in wind.grains {
                let position = wind.position(of: grain, at: time, width: width, height: height)
                #expect(position.x >= 0 && position.x < width)
                #expect(position.y >= 0 && position.y <= height)
            }
        }
    }

    @Test func travelOnlyMovesForward() {
        let wind = SandWind(count: 0, seed: 3)
        var previous = wind.travel(at: -30)
        for time in Array(stride(from: -29.5, through: 90.0, by: 0.5)) {
            let current = wind.travel(at: time)
            #expect(current > previous)
            previous = current
        }
    }

    @Test func zeroOrNegativeBoxAndNonFiniteTimeAreSafe() {
        let wind = SandWind(count: 10, seed: 5)
        let grain = wind.grains[0]
        let empty = wind.position(of: grain, at: 3, width: 0, height: 100)
        #expect(empty.x == 0 && empty.y == 0)
        let negative = wind.position(of: grain, at: 3, width: -20, height: -5)
        #expect(negative.x == 0 && negative.y == 0)
        #expect(wind.position(of: grain, at: .nan, width: 100, height: 100).x == 0)
        #expect(wind.gust(at: .nan) == 0)
        #expect(wind.travel(at: .infinity) == 0)
    }

    @Test func reduceMotionRemovesTheSand() {
        #expect(SandWind.forMotion(reduceMotion: true).grains.isEmpty)
        #expect(SandWind.forMotion(reduceMotion: false).grains.count == SandWind.maximumGrainCount)
    }
}
