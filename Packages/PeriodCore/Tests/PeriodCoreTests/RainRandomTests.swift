import Testing
@testable import PeriodCore

@Suite struct RainRandomTests {
    @Test func sameSeedGivesTheSameSequence() {
        var first = RainRandom(seed: 42)
        var second = RainRandom(seed: 42)
        let firstValues = (0..<100).map { _ in first.next() }
        let secondValues = (0..<100).map { _ in second.next() }
        #expect(firstValues == secondValues)
    }

    @Test func unitValuesStayInTheHalfOpenInterval() {
        var random = RainRandom(seed: 5)
        let values = (0..<10_000).map { _ in random.unit() }
        #expect(values.allSatisfy({ $0 >= 0 && $0 < 1 }))
        #expect(values.contains(where: { $0 > 0.9 }))
        #expect(values.contains(where: { $0 < 0.1 }))
    }

    @Test func rangeStaysWithinBoundsAndHandlesInvertedRanges() {
        var random = RainRandom(seed: 6)
        let values = (0..<1_000).map { _ in random.range(-2, 3) }
        #expect(values.allSatisfy({ $0 >= -2 && $0 < 3 }))
        #expect(random.range(5, 2) == 5)
    }

    @Test func chanceClampsToZeroAndOne() {
        var random = RainRandom(seed: 8)
        let zero = random.chance(0)
        let negative = random.chance(-3)
        let one = random.chance(1)
        let four = random.chance(4)
        #expect(!zero)
        #expect(!negative)
        #expect(one)
        #expect(four)
    }
}
