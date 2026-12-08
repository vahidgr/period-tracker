import Foundation
import Testing
@testable import PeriodCore

@Suite struct RedSunFadeTests {
    /// Times across several cycles, including negative times.
    var samples: [Double] {
        Array(stride(from: -40.0, through: 60.0, by: 0.37))
    }

    @Test func envelopeStaysWithinUnitRange() {
        for period in [10.0, 13.0, 16.0] {
            let fade = RedSunFade(period: period)
            for time in samples {
                let value = fade.envelope(at: time)
                #expect(value >= 0 && value <= 1)
            }
        }
    }

    @Test func envelopeRepeatsEveryCycle() {
        for period in [10.0, 13.0, 16.0] {
            let fade = RedSunFade(period: period)
            for time in samples {
                #expect(abs(fade.envelope(at: time) - fade.envelope(at: time + period)) < 1e-9)
                #expect(abs(fade.envelope(at: time) - fade.envelope(at: time - 2 * period)) < 1e-9)
            }
        }
    }

    @Test func envelopeChangesSmoothlyFromFrameToFrame() {
        let fade = RedSunFade(period: 13)
        for time in Array(stride(from: 0.0, to: 26.0, by: 1.0 / 30)) {
            let step = abs(fade.envelope(at: time + 1.0 / 30) - fade.envelope(at: time))
            #expect(step < 0.05)
        }
    }

    @Test func periodIsClampedToTheBriefRange() {
        #expect(RedSunFade(period: 1).period == 10)
        #expect(RedSunFade(period: 99).period == 16)
        #expect(RedSunFade(period: 12).period == 12)
        #expect(RedSunFade(period: .nan).period == RedSunFade.defaultPeriod)
        #expect(RedSunFade().period == 13)
    }

    @Test func strengthSweepsFromDimToBrightWithinItsRange() {
        let fade = RedSunFade(period: 13)
        let range = RedSunFade.strengthRange
        #expect(fade.strength(at: 0) < 0.25)
        #expect(fade.strength(at: 6.5) > 0.45)
        for time in samples {
            let strength = fade.strength(at: time)
            #expect(strength >= range.lowerBound - 1e-12 && strength <= range.upperBound + 1e-12)
        }
    }

    @Test func reduceMotionHoldsTheStaticStrength() {
        let fade = RedSunFade()
        #expect(RedSunFade.staticStrength == 0.35)
        #expect(RedSunFade.strengthRange.contains(RedSunFade.staticStrength))
        for time in samples {
            #expect(fade.strength(at: time, reduceMotion: true) == RedSunFade.staticStrength)
        }
    }

    @Test func sinkStaysWithinTheMaximumAndFollowsBrightness() {
        let fade = RedSunFade(period: 13)
        for time in samples {
            let sink = fade.sink(at: time, reduceMotion: false)
            #expect(sink >= 0 && sink <= RedSunFade.maximumSink)
        }
        #expect(fade.sink(at: 0, reduceMotion: false) > fade.sink(at: 6.5, reduceMotion: false))
    }

    @Test func reduceMotionKeepsTheSunAtOneSinkDepth() {
        let fade = RedSunFade()
        let expected = fade.sink(at: 0, reduceMotion: true)
        for time in samples {
            #expect(fade.sink(at: time, reduceMotion: true) == expected)
        }
    }

    @Test func nonFiniteTimeFallsBackToTheStaticMidpoint() {
        let fade = RedSunFade()
        #expect(fade.envelope(at: .nan) == 0.5)
        #expect(abs(fade.strength(at: .infinity) - RedSunFade.staticStrength) < 1e-12)
    }
}
