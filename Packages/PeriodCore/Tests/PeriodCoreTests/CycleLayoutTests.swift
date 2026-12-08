import CoreGraphics
import Testing
@testable import PeriodCore

@Suite struct CycleLayoutTests {
    @Test func roomyPhoneShowsBeaverAtFullSizes() {
        let layout = CycleLayout.make(in: CGSize(width: 375, height: 560), spacing: 16, mascotAvailable: true)
        #expect(layout.showsMascot)
        #expect(layout.mascotSide == CycleLayout.maxMascotSide)
        #expect(layout.ringSide == CycleLayout.maxRingSide)
    }

    @Test func ringAndBeaverNeverExceedTheHeroHeight() {
        let spacing: CGFloat = 16
        for width in stride(from: 120.0, through: 600, by: 37) {
            for height in stride(from: 0.0, through: 800, by: 13) {
                let layout = CycleLayout.make(
                    in: CGSize(width: width, height: height),
                    spacing: spacing,
                    mascotAvailable: true
                )
                let stack = layout.ringSide + (layout.showsMascot ? layout.mascotSide + spacing : 0)
                #expect(stack <= height + 0.001, "width \(width) height \(height)")
                #expect(layout.ringSide <= width + 0.001)
                #expect(layout.ringSide >= 0)
                #expect(layout.mascotSide >= 0)
            }
        }
    }

    @Test func beaverIsHiddenWhenTheRingWouldBeTooSmall() {
        let layout = CycleLayout.make(in: CGSize(width: 300, height: 200), spacing: 16, mascotAvailable: true)
        #expect(!layout.showsMascot)
        #expect(layout.mascotSide == 0)
        #expect(layout.ringSide == 200)
    }

    @Test func platformWithoutBeaverShowsRingOnly() {
        let layout = CycleLayout.make(in: CGSize(width: 200, height: 300), spacing: 8, mascotAvailable: false)
        #expect(!layout.showsMascot)
        #expect(layout.mascotSide == 0)
        #expect(layout.ringSide == 200)
    }

    @Test func ringShrinksToTheShorterSide() {
        let layout = CycleLayout.make(in: CGSize(width: 390, height: 90), spacing: 16, mascotAvailable: false)
        #expect(layout.ringSide == 90)
    }

    @Test func emptySpaceGivesZeroSizes() {
        let layout = CycleLayout.make(in: CGSize(width: -5, height: 0), spacing: 16, mascotAvailable: true)
        #expect(layout == CycleLayout(showsMascot: false, mascotSide: 0, ringSide: 0))
    }

    @Test func beaverTakesItsShareOfTallSpaceAndRingKeepsTheRest() {
        // Budget 300 after the 16 pt gap: beaver 40% = 120, ring gets the remaining 180.
        let layout = CycleLayout.make(in: CGSize(width: 390, height: 316), spacing: 16, mascotAvailable: true)
        #expect(layout.showsMascot)
        #expect(layout.mascotSide == 120)
        #expect(layout.ringSide == 180)
    }
}
