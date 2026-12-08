import Foundation
import Testing
@testable import PeriodCore

@Suite struct RedSunGeometryTests {
    @Test func sunIsCentredHorizontallyAndSinksWithTheSink() {
        let geometry = RedSunGeometry(width: 390, height: 844)
        let risen = geometry.sunCentre(sink: 0)
        let sunk = geometry.sunCentre(sink: 0.35)
        #expect(Double(risen.x) == 195)
        #expect(sunk.y > risen.y)
        // CGFloat is single precision on watchOS, so compare to a thousandth of a point.
        #expect(abs(Double(sunk.y - risen.y) - 0.35 * geometry.sunRadius) < 1e-3)
    }

    @Test func sunIsALowDiscNearTheHorizon() {
        let geometry = RedSunGeometry(width: 390, height: 844)
        let risen = geometry.sunCentre(sink: 0)
        #expect(Double(risen.y) > geometry.height * 0.6)
        #expect(Double(risen.y) < geometry.horizonY)
    }

    @Test func sunRadiusIsAShareOfTheWidthCappedByTheHeight() {
        #expect(abs(RedSunGeometry(width: 390, height: 844).sunRadius - 78) < 1e-9)
        #expect(abs(RedSunGeometry(width: 1000, height: 300).sunRadius - 90) < 1e-9)
    }

    @Test func zeroSizeIsSafe() {
        let empty = RedSunGeometry(size: .zero)
        #expect(empty.sunRadius == 0)
        #expect(Double(empty.sunCentre(sink: 0.2).x) == 0)
        #expect(empty.ridgeY(atX: 10) == empty.horizonY)
    }

    @Test func negativeAndNonFiniteSizesCountAsZero() {
        let geometry = RedSunGeometry(width: -40, height: .nan)
        #expect(geometry.width == 0)
        #expect(geometry.height == 0)
        #expect(geometry.sunRadius == 0)
        #expect(geometry.ridgeY(atX: 10) == geometry.horizonY)
    }

    @Test func ridgeStaysNearTheHorizon() {
        let geometry = RedSunGeometry(width: 390, height: 844)
        for step in 0...40 {
            let x = 390 * Double(step) / 40
            #expect(abs(geometry.ridgeY(atX: x) - geometry.horizonY) <= 0.016 * 844 + 1e-9)
        }
    }
}
