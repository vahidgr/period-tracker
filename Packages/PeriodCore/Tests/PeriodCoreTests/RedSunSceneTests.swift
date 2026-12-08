import SwiftUI
import Testing
@testable import PeriodCore

/// Renders the scene headlessly, so the Canvas drawing path runs for each variant. No window is hosted.
@Suite struct RedSunSceneTests {
    @MainActor
    @Test func dayFrameRendersAtThePhoneSize() {
        let scene = RedSunScene(palette: WeatherCondition.redSky.palette(isNight: false), isNight: false)
            .frame(width: 390, height: 844)
        let renderer = ImageRenderer(content: scene)
        renderer.scale = 1
        #expect(renderer.cgImage?.width == 390)
        #expect(renderer.cgImage?.height == 844)
    }

    @MainActor
    @Test func nightFrameRendersAtThePhoneSize() {
        let scene = RedSunScene(palette: WeatherCondition.redSkyNight.palette(isNight: true), isNight: true)
            .frame(width: 390, height: 844)
        let renderer = ImageRenderer(content: scene)
        renderer.scale = 1
        #expect(renderer.cgImage?.width == 390)
        #expect(renderer.cgImage?.height == 844)
    }
}
