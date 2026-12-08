import Testing
@testable import PeriodCore

@Suite struct RedSunLightTests {
    @Test func dayLightStaysUnderTheLuminanceCap() {
        for colour in RedSunLight.day.lightColours {
            #expect(colour.relativeLuminance <= RedSunLight.luminanceCap)
        }
    }

    @Test func nightLightStaysUnderTheLuminanceCap() {
        for colour in RedSunLight.night.lightColours {
            #expect(colour.relativeLuminance <= RedSunLight.luminanceCap)
        }
    }

    @Test func capKeepsWhiteTextAboveFourPointFiveToOne() {
        let contrast = 1.05 / (RedSunLight.luminanceCap + 0.05)
        #expect(contrast >= 4.5)
    }

    @Test func luminanceOfWhiteAndBlackAreTheExtremes() {
        #expect(abs(RedSunLight.RGB(hex: 0xFFFFFF).relativeLuminance - 1) < 1e-9)
        #expect(RedSunLight.RGB(hex: 0x000000).relativeLuminance == 0)
    }

    @Test func mixIsClampedToItsEnds() {
        let black = RedSunLight.RGB(hex: 0x000000)
        let white = RedSunLight.RGB(hex: 0xFFFFFF)
        #expect(RedSunLight.RGB.mix(black, white, 2) == white)
        #expect(RedSunLight.RGB.mix(black, white, -1) == black)
    }

    @Test func nightSelectionUsesTheNightPalette() {
        #expect(RedSunLight.forNight(true) == RedSunLight.night)
        #expect(RedSunLight.forNight(false) == RedSunLight.day)
    }
}
