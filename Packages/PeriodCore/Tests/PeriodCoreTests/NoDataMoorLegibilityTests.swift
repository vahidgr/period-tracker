import Testing
@testable import PeriodCore

@Suite struct NoDataMoorLegibilityTests {
    private let frames = [
        NoDataMoorFrame(width: 393, height: 852),
        NoDataMoorFrame(width: 184, height: 224),
        NoDataMoorFrame(width: 1024, height: 1366),
        NoDataMoorFrame(width: 1366, height: 1024),
        NoDataMoorFrame(width: 1440, height: 900),
        NoDataMoorFrame(width: 160, height: 160),
    ]

    @Test func bandIsTheMiddleSixtyPercentAndStarCapFollowsIt() {
        #expect(NoDataMoorLegibility.isInBand(u: 0.2, v: 0.2))
        #expect(NoDataMoorLegibility.isInBand(u: 0.8, v: 0.8))
        #expect(!NoDataMoorLegibility.isInBand(u: 0.1, v: 0.5))
        #expect(NoDataMoorLegibility.starAlphaCap(u: 0.5, v: 0.5) == 0.25)
        #expect(NoDataMoorLegibility.starAlphaCap(u: 0.1, v: 0.5) == 1)
    }

    @Test func dayBandNeverLighterThanTheCeiling() {
        let times: [Double?] = [nil, 0, 9.0, 11.75, 13.0, 15.25, 100.5]
        var worst = 0.0
        for frame in frames {
            for time in times {
                for iu in 0...30 {
                    for iv in 0...30 {
                        let u = 0.2 + 0.6 * Double(iu) / 30
                        let v = 0.2 + 0.6 * Double(iv) / 30
                        let colour = NoDataMoorLegibility.bandColour(
                            u: u, v: v, isNight: false, time: time, frame: frame
                        )
                        #expect(NoDataMoorLegibility.isNoLighterThanCeiling(colour))
                        worst = max(worst, colour.luminance)
                    }
                }
            }
        }
        // math-A §4 expects a worst case of about 0.1434 and a conservative bound of 0.1451; the ceiling is 0.1518.
        #expect(worst <= NoDataMoorColor(hex: 0x656D7D).luminance + 1e-9)
    }

    @Test func nightBandStaysWithinTheBruteForceBound() {
        var worst = 0.0
        for frame in frames {
            for time in [nil, 0.0, 11.75, 15.25] as [Double?] {
                for iu in 0...30 {
                    for iv in 0...30 {
                        let u = 0.2 + 0.6 * Double(iu) / 30
                        let v = 0.2 + 0.6 * Double(iv) / 30
                        let colour = NoDataMoorLegibility.bandColour(
                            u: u, v: v, isNight: true, time: time, frame: frame
                        )
                        worst = max(worst, colour.luminance)
                    }
                }
            }
        }
        // math-A section 4: the brute-force night maximum is 0.0305 (44.1, 49.1, 57.5).
        #expect(worst <= 0.0305 + 0.0005)
    }

    @Test func ceilingCheckRejectsALighterColour() {
        #expect(!NoDataMoorLegibility.isNoLighterThanCeiling(NoDataMoorColor(hex: 0xFFFFFF)))
        #expect(NoDataMoorLegibility.isNoLighterThanCeiling(NoDataMoorLegibility.dayCeiling))
    }

    @Test func starInBandIsCappedAtTheWorkedPixel() {
        // math-A §4: 0.25 star over the night gradient at v = 0.38 gives (72.3, 76.3, 85.2).
        let pixel = NoDataMoorLegibility.nightStarPixel(u: 0.5, v: 0.38, starAlpha: 0.55)
        let bytes = [pixel.red, pixel.green, pixel.blue].map { $0 * 255 }
        #expect(abs(bytes[0] - 72.3) < 0.2)
        #expect(abs(bytes[1] - 76.3) < 0.2)
        #expect(abs(bytes[2] - 85.2) < 0.2)
        #expect(abs(pixel.luminance - 0.0726) < 0.001)
    }

    @Test func starOutsideBandKeepsItsAlpha() {
        let inside = NoDataMoorLegibility.nightStarPixel(u: 0.5, v: 0.38, starAlpha: 0.55)
        let outside = NoDataMoorLegibility.nightStarPixel(u: 0.05, v: 0.38, starAlpha: 0.55)
        #expect(outside.luminance > inside.luminance)
    }

    @Test func nonFiniteOrOutOfRangeInputIsClamped() {
        let frame = NoDataMoorFrame(width: 393, height: 852)
        let clamped = NoDataMoorLegibility.bandColour(u: 4, v: -2, isNight: false, time: nil, frame: frame)
        let corner = NoDataMoorLegibility.bandColour(u: 1, v: 0, isNight: false, time: nil, frame: frame)
        #expect(clamped == corner)
        #expect(NoDataMoorLegibility.nightStarPixel(u: 0.5, v: 0.38, starAlpha: 9)
            == NoDataMoorLegibility.nightStarPixel(u: 0.5, v: 0.38, starAlpha: 1))
        // NaN clamps to 0, which is outside the band, so the cap is 1.
        #expect(NoDataMoorLegibility.starAlphaCap(u: .nan, v: .nan) == 1)
    }
}
