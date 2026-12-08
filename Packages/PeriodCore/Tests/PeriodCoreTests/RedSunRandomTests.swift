import Testing
@testable import PeriodCore

@Suite struct RedSunRandomTests {
    @Test func sameSeedRepeatsTheSequence() {
        var first = RedSunRandom(seed: 99)
        var second = RedSunRandom(seed: 99)
        for _ in 0..<50 {
            let a = first.nextUnit()
            let b = second.nextUnit()
            #expect(a == b)
        }
    }

    @Test func differentSeedsGiveDifferentSequences() {
        var first = RedSunRandom(seed: 1)
        var second = RedSunRandom(seed: 2)
        let a = first.nextUnit()
        let b = second.nextUnit()
        #expect(a != b)
    }

    @Test func unitValuesStayInTheHalfOpenInterval() {
        var random = RedSunRandom(seed: 0)
        for _ in 0..<1000 {
            let value = random.nextUnit()
            #expect(value >= 0 && value < 1)
        }
    }

    @Test func rangeValuesStayWithinTheirBounds() {
        var random = RedSunRandom(seed: 5)
        for _ in 0..<500 {
            let value = random.next(in: -2...3)
            #expect(value >= -2 && value <= 3)
        }
    }
}
