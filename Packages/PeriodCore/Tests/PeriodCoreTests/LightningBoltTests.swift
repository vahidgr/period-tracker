import CoreGraphics
import Foundation
import Testing
@testable import PeriodCore

@Suite struct LightningBoltTests {
    static let bounds = CGRect(x: 0, y: 0, width: 402, height: 874)

    func makeStrike(seed: UInt64, baseY: CGFloat = 360) -> LightningStrike? {
        LightningStrike.make(seed: seed, in: Self.bounds) { _ in baseY }
    }

    @Test func boltStartsAtTheCloudBaseAndEndsBelowIt() throws {
        let baseY: CGFloat = 360
        let strike = try #require(makeStrike(seed: 7, baseY: baseY))
        let bolt = strike.bolt
        #expect(bolt.origin.y == baseY)
        #expect(bolt.trunk.first == bolt.origin)
        #expect(bolt.trunk.last == bolt.terminus)
        #expect(bolt.terminus.y > baseY)
    }

    @Test func boltStaysInsideTheScreenBounds() throws {
        for seed in 1...50 {
            let strike = try #require(makeStrike(seed: UInt64(seed)))
            let points = strike.bolt.trunk + strike.bolt.branches.flatMap(\.points)
            for point in points {
                #expect(point.x >= Self.bounds.minX && point.x <= Self.bounds.maxX)
                #expect(point.y >= Self.bounds.minY && point.y <= Self.bounds.maxY)
            }
        }
    }

    @Test func sameSeedGivesTheSameBolt() throws {
        let first = try #require(makeStrike(seed: 42))
        let second = try #require(makeStrike(seed: 42))
        #expect(first == second)
        #expect(first.bolt == second.bolt)
    }

    @Test func differentSeedsGiveDifferentBolts() throws {
        let first = try #require(makeStrike(seed: 1))
        let second = try #require(makeStrike(seed: 2))
        #expect(first.bolt != second.bolt)
    }

    @Test func boltForksIntoBranches() throws {
        var forked = 0
        for seed in 1...20 {
            let strike = try #require(makeStrike(seed: UInt64(seed)))
            if !strike.bolt.branches.isEmpty { forked += 1 }
            for branch in strike.bolt.branches {
                #expect(branch.points.count >= 2)
                #expect(branch.level == 1 || branch.level == 2)
            }
        }
        #expect(forked >= 15)
    }

    @Test func strokeCountIsBetweenOneAndFour() throws {
        for seed in 1...300 {
            let strike = try #require(makeStrike(seed: UInt64(seed)))
            #expect(LightningStrike.strokeCountRange.contains(strike.strokes.count))
        }
    }

    @Test func strokeCountMapsTheUnitIntervalAcrossOneToFour() {
        #expect(LightningStrike.strokeCount(forUnit: 0) == 1)
        #expect(LightningStrike.strokeCount(forUnit: 0.3) == 2)
        #expect(LightningStrike.strokeCount(forUnit: 0.7) == 3)
        #expect(LightningStrike.strokeCount(forUnit: 0.99) == 4)
    }

    @Test func returnStrokesLandWithinAboutTwoHundredFiftyMilliseconds() throws {
        for seed in 1...100 {
            let strike = try #require(makeStrike(seed: UInt64(seed)))
            let starts = strike.strokes.map(\.start)
            let span = (starts.last ?? 0) - (starts.first ?? 0)
            #expect(span <= 0.25)
            #expect(starts == starts.sorted())
            #expect((strike.leaderStepTimes.last ?? 1) < (starts.first ?? 0))
        }
    }

    @Test func eachReturnStrokeIsDimmerThanTheOneBeforeIt() throws {
        for seed in 1...100 {
            let strike = try #require(makeStrike(seed: UInt64(seed)))
            let peaks = strike.strokes.map(\.peak)
            let dimmer = zip(peaks, peaks.dropFirst()).allSatisfy({ pair in pair.1 < pair.0 })
            #expect(dimmer)
        }
    }

    @Test func laterStrokesJitterTheChannelButKeepItsEnds() throws {
        for seed in 1...50 {
            let strike = try #require(makeStrike(seed: UInt64(seed)))
            #expect(strike.strokes.first?.channel.trunk == strike.bolt.trunk)
            for stroke in strike.strokes.dropFirst() {
                #expect(stroke.channel.trunk.first == strike.bolt.origin)
                #expect(stroke.channel.trunk.last == strike.bolt.terminus)
                #expect(stroke.channel.trunk != strike.bolt.trunk)
            }
        }
    }

    @Test func envelopeStaysWithinZeroAndOne() throws {
        for seed in 1...40 {
            let strike = try #require(makeStrike(seed: UInt64(seed)))
            for step in 0...300 {
                let value = strike.envelope(at: Double(step) * 0.002)
                #expect(value >= 0 && value <= 1)
            }
        }
    }

    @Test func envelopeDecaysAfterItsPeak() throws {
        for seed in 1...40 {
            let strike = try #require(makeStrike(seed: UInt64(seed)))
            let samples = (0...500).map { step -> (time: Double, value: Double) in
                let time = Double(step) * 0.001
                return (time, strike.envelope(at: time))
            }
            let peak = try #require(samples.max(by: { $0.value < $1.value }))
            #expect(peak.value > 0.9)
            #expect(strike.envelope(at: peak.time + 0.25) < 0.5 * peak.value)
            #expect(strike.envelope(at: peak.time + 0.25) < strike.envelope(at: peak.time))
        }
    }

    @Test func strikeIsSilentBeforeItStartsAndAfterItsDuration() throws {
        let strike = try #require(makeStrike(seed: 5))
        #expect(strike.duration == 0.5)
        #expect(strike.envelope(at: -0.1) == 0)
        #expect(strike.envelope(at: 0) == 0)
        #expect(strike.envelope(at: strike.duration) == 0)
        #expect(strike.envelope(at: strike.duration + 1) == 0)
    }

    @Test func leaderRevealsInStepsBeforeTheFirstStroke() throws {
        let strike = try #require(makeStrike(seed: 9))
        let firstStroke = strike.strokes.first?.start ?? 0
        #expect(strike.leaderStepsRevealed(at: 0) <= 1)
        #expect(strike.leaderStepsRevealed(at: firstStroke) == strike.leaderStepTimes.count)
        #expect(strike.leaderStepsRevealed(at: -1) == 0)
    }

    @Test func zeroAndNegativeSizesAreSafe() {
        let degenerate: [CGRect] = [
            .zero,
            CGRect(x: 0, y: 0, width: Double.nan, height: 40),
            CGRect(x: 0, y: 0, width: 402, height: 0),
            CGRect(x: 0, y: 0, width: 0, height: 874),
        ]
        for bounds in degenerate {
            let strike = LightningStrike.make(seed: 3, in: bounds) { _ in 100 }
            #expect(strike == nil)
            let bolt = LightningBolt.generate(seed: 3, from: .zero, to: CGPoint(x: 10, y: 10), in: bounds)
            #expect(bolt == nil)
        }
    }

    @Test func noStrikeWhenTheCloudBaseLeavesNoRoomOrIsNotFinite() {
        let atBottom = LightningStrike.make(seed: 3, in: Self.bounds) { _ in Self.bounds.maxY }
        #expect(atBottom == nil)
        let notFinite = LightningStrike.make(seed: 3, in: Self.bounds) { _ in .nan }
        #expect(notFinite == nil)
        let aboveScreen = LightningStrike.make(seed: 3, in: Self.bounds) { _ in -50 }
        #expect(aboveScreen == nil)
    }

    @Test func generateRejectsATerminusAboveTheOrigin() {
        let bolt = LightningBolt.generate(
            seed: 1, from: CGPoint(x: 10, y: 50), to: CGPoint(x: 10, y: 20), in: Self.bounds
        )
        #expect(bolt == nil)
    }

    @Test func intervalsStayBetweenSixAndFourteenSeconds() {
        for seed in 1...20 {
            var schedule = LightningSchedule(seed: UInt64(seed))
            for _ in 0..<500 {
                let interval = schedule.nextInterval()
                #expect(interval >= 6 && interval <= 14)
            }
        }
    }

    @Test func intervalsSpanTheWholeRange() {
        var schedule = LightningSchedule(seed: 99)
        let intervals = (0..<5000).map { _ in schedule.nextInterval() }
        #expect((intervals.min() ?? 0) < 6.5)
        #expect((intervals.max() ?? 0) > 13.5)
    }

    @Test func sameSeedGivesTheSameSchedule() {
        var first = LightningSchedule(seed: 9)
        var second = LightningSchedule(seed: 9)
        for _ in 0..<20 {
            let firstInterval = first.nextInterval()
            let secondInterval = second.nextInterval()
            #expect(firstInterval == secondInterval)
            let firstSeed = first.nextStrikeSeed()
            let secondSeed = second.nextStrikeSeed()
            #expect(firstSeed == secondSeed)
        }
    }
}

@Suite struct ThunderRandomTests {
    @Test func sameSeedGivesTheSameSequence() {
        var first = ThunderRandom(seed: 42)
        var second = ThunderRandom(seed: 42)
        for _ in 0..<50 {
            let a = first.next()
            let b = second.next()
            #expect(a == b)
        }
    }

    @Test func unitStaysInZeroUpToOne() {
        var random = ThunderRandom(seed: 7)
        for _ in 0..<2000 {
            let value = random.unit()
            #expect(value >= 0 && value < 1)
        }
    }

    @Test func rangeAndSignedStayWithinTheirBounds() {
        var random = ThunderRandom(seed: 13)
        for _ in 0..<2000 {
            let ranged = random.range(6, 14)
            #expect(ranged >= 6 && ranged < 14)
            let signed = random.signed()
            #expect(signed >= -1 && signed < 1)
        }
    }
}
