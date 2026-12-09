import CoreGraphics
import Testing
@testable import PeriodCore

@Suite struct NoDataMoorFrameTests {
    @Test func iPhoneFrameHasTheWorkedAspect() {
        let frame = NoDataMoorFrame(width: 393, height: 852)
        #expect(abs(frame.aspect - 0.461268) < 1e-6)
        // math-A E1 uses u = 0.5, which gives ξ = 0.2A.
        #expect(abs(frame.xi(u: 0.5) - 0.092254) < 1e-6)
    }

    @Test func degenerateSidesCountAsEmpty() {
        for frame in [
            NoDataMoorFrame(width: 0, height: 852),
            NoDataMoorFrame(width: 393, height: 0),
            NoDataMoorFrame(width: -4, height: 852),
            NoDataMoorFrame(width: .nan, height: 852),
            NoDataMoorFrame(size: CGSize(width: CGFloat.infinity, height: 10)),
        ] {
            #expect(frame.isEmpty)
            #expect(frame.aspect == 0)
            #expect(frame.samples(step: 3).isEmpty)
        }
    }

    @Test func gatesUseTheSpecThresholds() {
        #expect(NoDataMoorFrame(width: 100, height: 249.9).showsTree == false)
        #expect(NoDataMoorFrame(width: 100, height: 250).showsTree)
        #expect(NoDataMoorFrame(width: 100, height: 250).showsGroundWisps)
        #expect(NoDataMoorFrame(width: 100, height: 119.9).showsRim == false)
        #expect(NoDataMoorFrame(width: 100, height: 120).showsRim)
    }

    @Test func stepsTakeTheSmallerOfTheCapAndTheProportion() {
        let tall = NoDataMoorFrame(width: 393, height: 852)
        #expect(tall.ridgeStep == 3)
        #expect(abs(tall.fogStep - 6) < 1e-12)
        let short = NoDataMoorFrame(width: 393, height: 200)
        #expect(abs(short.ridgeStep - 0.72) < 1e-12)
        #expect(abs(short.fogStep - 3.5) < 1e-12)
    }

    @Test func samplesIncludeBothEndsAndNeverExceedTheStep() {
        let frame = NoDataMoorFrame(width: 393, height: 852)
        let xs = frame.samples(step: frame.ridgeStep)
        #expect(xs.first == 0)
        #expect(xs.last == 393)
        for (a, b) in zip(xs, xs.dropFirst()) {
            #expect(b - a <= frame.ridgeStep + 1e-9)
            #expect(b > a)
        }
    }

    @Test func nonPositiveOrNonFiniteStepGivesNoSamples() {
        let frame = NoDataMoorFrame(width: 393, height: 852)
        #expect(frame.samples(step: 0).isEmpty)
        #expect(frame.samples(step: -3).isEmpty)
        #expect(frame.samples(step: .nan).isEmpty)
    }

    @Test func hugeWidthOverTinyHeightIsCappedNotTrapped() {
        let frame = NoDataMoorFrame(width: 1e30, height: 1e-3)
        let xs = frame.samples(step: frame.ridgeStep)
        #expect(xs.count == 10_001)
        #expect(xs.first == 0)
        #expect(xs.last == 1e30)
    }

    @Test func xiClampsNonFiniteInputToZero() {
        let frame = NoDataMoorFrame(width: 393, height: 852)
        #expect(frame.xi(u: .nan) == frame.xi(u: 0))
        #expect(frame.xi(u: .infinity).isFinite)
    }
}
