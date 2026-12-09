import Foundation
import SwiftUI
import Testing
@testable import PeriodCore

@Suite struct NoDataMoorPainterTests {
    @MainActor
    @Test func dayAndNightFramesRenderDeterministicallyAndDiffer() {
        func render(_ isNight: Bool) -> [UInt8]? {
            let renderer = ImageRenderer(content: NoDataMoorScene(isNight: isNight, frozenAt: Date(timeIntervalSince1970: 0))
                .frame(width: 393, height: 852))
            renderer.scale = 1
            return noDataMoorPixelBytes(renderer.cgImage)
        }
        let dayFirst = render(false)
        #expect(dayFirst != nil)
        #expect(dayFirst == render(false))
        let night = render(true)
        #expect(night != nil)
        #expect(night != dayFirst)
    }

    @Test func starsInsideTheBandAreDrawnAtMostAtTheCap() {
        let stars = ForecastStarField.stars(count: 1000)
        var inBandCapped = 0
        for time in [nil, 0.0, 1.3, 77.7] as [Double?] {
            for star in stars {
                let drawn = NoDataMoorPainter.drawnStarAlpha(star, time: time)
                let raw = ForecastStarField.alpha(of: star, time: time)
                if NoDataMoorLegibility.isInBand(u: star.u, v: star.v) {
                    #expect(drawn <= 0.25 + 1e-12)
                    if raw > 0.25 {
                        inBandCapped += 1
                        #expect(drawn == 0.25)
                    }
                } else {
                    #expect(drawn == raw)
                }
            }
        }
        // The cap must actually bite for some stars, or the check proves nothing.
        #expect(inBandCapped > 0)
    }

    @MainActor
    @Test func emptyCanvasDrawsNothingAndDoesNotCrash() {
        let renderer = ImageRenderer(content: NoDataMoorScene(isNight: true, frozenAt: Date(timeIntervalSince1970: 0))
            .frame(width: 0, height: 0))
        renderer.scale = 1
        #expect(renderer.cgImage == nil || renderer.cgImage?.width == 0)
    }
}
