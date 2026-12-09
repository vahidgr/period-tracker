import Foundation
import SwiftUI
import Testing
@testable import PeriodCore

@MainActor
@Suite struct NoDataMoorSceneTests {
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
