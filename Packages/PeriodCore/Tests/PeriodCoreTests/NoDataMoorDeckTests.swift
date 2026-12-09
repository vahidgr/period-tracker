import Foundation
import Testing
@testable import PeriodCore

@Suite struct NoDataMoorDeckTests {
    private let frame = NoDataMoorFrame(width: 393, height: 852)

    @Test func tableHasFiveElementsAlternatingLightAndDark() {
        let elements = NoDataMoorDeck.elements
        #expect(elements.count == 5)
        #expect(elements.map(\.isDark) == [false, true, false, true, false])
        #expect(elements.map(\.uCentre) == [0.20, 0.60, 0.85, 0.05, 0.45])
    }

    @Test func frozenAndZeroTimeGiveNoOffset() {
        #expect(NoDataMoorDeck.offset(time: nil, frame: frame) == 0)
        #expect(NoDataMoorDeck.offset(time: 0, frame: frame) == 0)
    }

    @Test func offsetStaysInOnePeriodAndWrapsAfterOneCycle() {
        let period = NoDataMoorDeck.periodW * frame.width
        let cycleSeconds = period / (NoDataMoorDeck.speedH * frame.height)
        for t in [1.0, 37.5, 500.25] {
            let offset = NoDataMoorDeck.offset(time: t, frame: frame)
            #expect(offset >= 0 && offset < period)
            let wrapped = NoDataMoorDeck.offset(time: t + cycleSeconds, frame: frame)
            #expect(abs(wrapped - offset) < 1e-6)
        }
    }

    @Test func copiesOfTheWidestElementTileTheWholeWidth() {
        let widest = NoDataMoorDeck.elements[0]
        for step in 0...40 {
            let offset = Double(step) * 3.7
            let centres = NoDataMoorDeck.copyCentres(widest, frame: frame, offset: offset)
            let half = widest.widthW * frame.width / 2
            for sample in 0...20 {
                let x = frame.width * Double(sample) / 20
                #expect(centres.contains { abs(x - $0) <= half })
            }
        }
    }

    @Test func everyCopyReturnedTouchesTheFrame() {
        for element in NoDataMoorDeck.elements {
            let half = element.widthW * frame.width / 2
            for offset in [0.0, 120.0, 400.0, 650.0] {
                for centre in NoDataMoorDeck.copyCentres(element, frame: frame, offset: offset) {
                    #expect(centre + half > 0 && centre - half < frame.width)
                }
            }
        }
    }

    @Test func emptyFrameDrawsNothing() {
        let empty = NoDataMoorFrame(width: 0, height: 852)
        #expect(NoDataMoorDeck.offset(time: 10, frame: empty) == 0)
        #expect(NoDataMoorDeck.copyCentres(NoDataMoorDeck.elements[0], frame: empty, offset: 0).isEmpty)
    }
}
