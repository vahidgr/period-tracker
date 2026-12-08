import Foundation
import Testing
@testable import PeriodCore

private func isClose(_ value: Double, _ target: Double, tolerance: Double = 1e-9) -> Bool {
    abs(value - target) <= tolerance
}

@Suite struct SunnyGlintsTests {
    @Test func sameSeedGivesTheSameSequence() {
        var first = SplitMix64(seed: 42)
        var second = SplitMix64(seed: 42)
        var mismatches = 0
        for _ in 0..<100 where first.next() != second.next() {
            mismatches += 1
        }
        #expect(mismatches == 0)
    }

    @Test func differentSeedsGiveDifferentSequences() {
        var first = SplitMix64(seed: 1)
        var second = SplitMix64(seed: 2)
        #expect(first.next() != second.next())
    }

    @Test func unitDrawsStayInTheHalfOpenInterval() {
        var rng = SplitMix64(seed: 7)
        var outside = 0
        for _ in 0..<10_000 {
            let value = rng.unit()
            if value < 0 || value >= 1 { outside += 1 }
        }
        #expect(outside == 0)
    }

    @Test func rangedDrawsStayInsideTheirRange() {
        var rng = SplitMix64(seed: 9)
        var outside = 0
        for _ in 0..<5_000 {
            let value = rng.unit(in: -3...3)
            if value < -3 || value > 3 { outside += 1 }
        }
        #expect(outside == 0)
    }

    @Test func mathHelpersClampAndSanitiseEveryInput() {
        #expect(SunnyMath.clamp01(-2) == 0)
        #expect(SunnyMath.clamp01(3) == 1)
        #expect(SunnyMath.clamp01(.nan) == 0)
        #expect(SunnyMath.finite(.infinity) == 0)
        #expect(SunnyMath.length(-4) == 0)
        #expect(SunnyMath.length(.nan) == 0)
        #expect(SunnyMath.length(12) == 12)
        #expect(SunnyMath.fract(-0.25) == 0.75)
        #expect(SunnyMath.fract(-1e-20) == 0)
        #expect(SunnyMath.fract(.infinity) == 0)
        #expect(SunnyMath.smoothstep(0, 1, 0.5) == 0.5)
        #expect(SunnyMath.smoothstep(0, 1, -1) == 0)
    }

    @Test func layoutIsCappedAndNegativeCountsGiveNoGlints() {
        #expect(SunnyGlintLayout.glints(seed: 1, count: -4).isEmpty)
        #expect(SunnyGlintLayout.glints(seed: 1, count: 0).isEmpty)
        #expect(SunnyGlintLayout.glints(seed: 1, count: 500).count == SunnyGlintLayout.maxCount)
    }

    @Test func layoutIsDeterministicForASeed() {
        #expect(SunnyGlintLayout.glints(seed: 3, count: 8) == SunnyGlintLayout.glints(seed: 3, count: 8))
        #expect(SunnyGlintLayout.glints(seed: 3, count: 8) != SunnyGlintLayout.glints(seed: 4, count: 8))
    }

    @Test func brightnessStaysWithinUnitRangeForAnyTime() {
        let glints = SunnyGlintLayout.glints(seed: 11, count: SunnyGlintLayout.maxCount)
        let times: [Double] = [-5_000, -1, 0, 0.5, 13.7, 1_000, 800_000_000, .nan, .infinity]
        var outside = 0
        for glint in glints {
            for time in times {
                let value = glint.brightness(at: time, reduceMotion: false)
                if value < 0 || value > 1 { outside += 1 }
            }
        }
        #expect(outside == 0)
    }

    @Test func glintCentresStayWithinTheSweepOvershoot() {
        let glints = SunnyGlintLayout.glints(seed: 21, count: SunnyGlintLayout.maxCount)
        var outside = 0
        for glint in glints {
            for step in 0..<400 {
                let c = glint.centre(at: Double(step) * 0.37)
                if c.x < -0.1 || c.x > 1.1 || c.y < -0.1 || c.y > 1.1 { outside += 1 }
            }
        }
        #expect(outside == 0)
    }

    @Test func reduceMotionSwitchesEveryGlintOffWhileMotionStillLightsThem() {
        let glints = SunnyGlintLayout.glints(seed: 5, count: SunnyGlintLayout.maxCount)
        var litUnderReduceMotion = 0
        var litWithMotion = 0
        for glint in glints {
            for step in 0..<400 {
                let time = Double(step) * 0.25
                if glint.brightness(at: time, reduceMotion: true) != 0 { litUnderReduceMotion += 1 }
                if glint.brightness(at: time, reduceMotion: false) > 0 { litWithMotion += 1 }
            }
        }
        #expect(litUnderReduceMotion == 0)
        #expect(litWithMotion > 0)
    }

    @Test func burstEnvelopeIsZeroForMostOfItsCycleAndPeaksInBursts() {
        var lowest = 1.0
        var highest = 0.0
        for step in 0..<20_000 {
            let value = SunnyBursts.envelope(time: Double(step) * 0.05, rate: 0.1, phase: 0.2)
            lowest = min(lowest, value)
            highest = max(highest, value)
        }
        #expect(lowest == 0)
        #expect(highest > 0.9)
    }

    @Test func burstEnvelopeHandlesNonFiniteInputs() {
        let value = SunnyBursts.envelope(time: .nan, rate: .infinity, phase: .nan)
        #expect(value >= 0 && value <= 1)
    }

    @Test func centreBandIsCappedAndTheEdgesGetFullLight() {
        var overCap = 0
        for x in stride(from: 0.2, through: 0.8, by: 0.05) {
            for y in stride(from: 0.2, through: 0.8, by: 0.05) {
                let lift = SunnyLegibility.allowedLift(x: x, y: y)
                if lift > SunnyLegibility.centreLiftCap + 1e-9 { overCap += 1 }
            }
        }
        #expect(overCap == 0)
        #expect(isClose(SunnyLegibility.allowedLift(x: 0, y: 0), 1))
        // The feather is 0.22, so an edge point 0.2 outside the band is nearly, not exactly, full light.
        #expect(SunnyLegibility.allowedLift(x: 1, y: 0.5) > 0.95)
        #expect(SunnyLegibility.allowedLift(x: 0.5, y: 1) > 0.95)
    }

    @Test func allowedLiftSanitisesNonFiniteCoordinates() {
        let value = SunnyLegibility.allowedLift(x: .nan, y: .infinity)
        #expect(value >= 0 && value <= 1)
    }

    @Test func luminanceMatchesWCAGReferenceValues() {
        #expect(isClose(SunnyLegibility.luminance(red: 1, green: 1, blue: 1), 1))
        #expect(SunnyLegibility.luminance(red: 0, green: 0, blue: 0) == 0)
        #expect(isClose(SunnyLegibility.luminance(red: 0.5, green: 0.5, blue: 0.5), 0.2140, tolerance: 0.001))
    }

    @Test func whiteTextKeepsFourPointFiveToOneAcrossTheCentreBand() {
        // Sunny palette sky from ForecastSky.swift (top 0x1E5FA8, bottom 0x4C92D0), under the veil, with the
        // central light cap added on top.
        var below = 0
        for y in stride(from: 0.2, through: 0.8, by: 0.05) {
            let ratio = SunnyLegibility.whiteContrast(
                topHex: 0x1E5FA8,
                bottomHex: 0x4C92D0,
                y: y,
                veil: SunnyLegibility.veilOpacity,
                additive: SunnyLegibility.centreLiftCap
            )
            if ratio < 4.5 { below += 1 }
        }
        #expect(below == 0)
    }

    @Test func topCornerKeepsFourPointFiveToOneWithTheBloomBudget() {
        // The sun's bloom, corona and one glint can all reach the top corner of the band together (0.09 of light).
        let ratio = SunnyLegibility.whiteContrast(
            topHex: 0x1E5FA8,
            bottomHex: 0x4C92D0,
            y: SunnyLegibility.bandLow,
            veil: SunnyLegibility.veilOpacity,
            additive: 0.09
        )
        #expect(ratio >= 4.5)
    }
}
