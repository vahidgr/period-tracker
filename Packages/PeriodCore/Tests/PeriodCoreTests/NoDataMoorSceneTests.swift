import Foundation
import SwiftUI
import Testing
@testable import PeriodCore

@MainActor
@Suite struct NoDataMoorSceneTests {
    @MainActor
    @Test func frozenFrameIgnoresTheDateAndIsIdentical() {
        let early = ImageRenderer(content: NoDataMoorScene(isNight: false, frozenAt: Date(timeIntervalSince1970: 0))
            .frame(width: 393, height: 852))
        let late = ImageRenderer(content: NoDataMoorScene(isNight: false, frozenAt: Date(timeIntervalSince1970: 5000))
            .frame(width: 393, height: 852))
        early.scale = 1
        late.scale = 1
        #expect(early.cgImage != nil)
        let a = noDataMoorPixelBytes(early.cgImage)
        let b = noDataMoorPixelBytes(late.cgImage)
        #expect(a != nil)
        #expect(a == b)
    }

    @MainActor
    @Test func frozenSceneRendersAtTheRequestedSize() {
        for isNight in [false, true] {
            let renderer = ImageRenderer(content: NoDataMoorScene(isNight: isNight, frozenAt: Date(timeIntervalSince1970: 0))
                .frame(width: 390, height: 844))
            renderer.scale = 1
            #expect(renderer.cgImage?.width == 390)
            #expect(renderer.cgImage?.height == 844)
        }
    }
}
