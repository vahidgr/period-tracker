import Testing
@testable import PeriodCore

@Suite struct NoDataMoorColorTests {
    @Test func hexDecodesToBytes() {
        #expect(NoDataMoorColor(hex: 0x656D7D).bytes == [101, 109, 125])
        #expect(NoDataMoorColor(hex: 0xC9CED8).bytes == [201, 206, 216])
    }

    @Test func koschmiederHazeMatchesTheWorkedValueO2() {
        // math-A O2: I = #0A0B0C, S = #2C313C, T = 0.22 gives (36.5, 40.6, 49.4).
        let object = NoDataMoorColor(hex: 0x0A0B0C)
        let airlight = NoDataMoorColor(hex: 0x2C313C)
        let hazed = NoDataMoorColor.haze(object: object, airlight: airlight, transmittance: 0.22)
        let exact = [36.52, 40.64, 49.44]
        let actual = [hazed.red, hazed.green, hazed.blue].map { $0 * 255 }
        for (a, e) in zip(actual, exact) {
            #expect(abs(a - e) < 0.05)
        }
        // The design hex #25292F differs in blue by about 2/255, within the stated tolerance.
        let design = NoDataMoorColor(hex: 0x25292F).bytes
        for (d, e) in zip(design, exact) {
            #expect(abs(Double(d) - e) <= 3)
        }
    }

    @Test func skyGradientEndsAtItsStops() {
        #expect(NoDataMoorColor.skyGradient(isNight: false, v: 0) == NoDataMoorColor.skyDayTop)
        #expect(NoDataMoorColor.skyGradient(isNight: false, v: 1) == NoDataMoorColor.skyDayBottom)
        #expect(NoDataMoorColor.skyGradient(isNight: true, v: 0) == NoDataMoorColor.skyNightTop)
        #expect(NoDataMoorColor.skyGradient(isNight: true, v: 1) == NoDataMoorColor.skyNightBottom)
    }

    @Test func coverageIsSourceOver() {
        let backdrop = NoDataMoorColor(hex: 0x203040)
        let fore = NoDataMoorColor(hex: 0xC9CED8)
        #expect(backdrop.covered(by: fore, alpha: 0) == backdrop)
        #expect(backdrop.covered(by: fore, alpha: 1) == fore)
        let half = backdrop.covered(by: fore, alpha: 0.5)
        #expect(abs(half.red - (backdrop.red + fore.red) / 2) < 1e-12)
    }

    @Test func outOfRangeComponentsClampToUnitInterval() {
        let c = NoDataMoorColor(red: 2, green: -1, blue: .nan)
        #expect(c.red == 1)
        #expect(c.green == 0)
        #expect(c.blue == 0)
        // Alpha above 1 clamps to 1, so the foreground shows through (within floating-point error).
        let clampedHigh = NoDataMoorColor(hex: 0xFFFFFF).covered(by: .skyDayTop, alpha: 7)
        #expect(abs(clampedHigh.red - NoDataMoorColor.skyDayTop.red) < 1e-12)
        #expect(abs(clampedHigh.blue - NoDataMoorColor.skyDayTop.blue) < 1e-12)
        #expect(NoDataMoorColor(hex: 0x000000).covered(by: .skyDayTop, alpha: -3) == NoDataMoorColor(hex: 0x000000))
    }
}
