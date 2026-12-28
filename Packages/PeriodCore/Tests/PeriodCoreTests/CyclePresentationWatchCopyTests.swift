import Testing
@testable import PeriodCore

@Suite struct CyclePresentationWatchCopyTests {
    @Test func watchNoDataHeadlineIsTheExactCopy() {
        #expect(CyclePresentation.watchNoDataHeadline == "No period logged yet")
    }

    @Test func watchNoDataHintIsTheExactCopy() {
        #expect(CyclePresentation.watchNoDataHint == "Swipe up to log a period.")
    }

    @Test func watchLoadFailedHeadlineMatchesTheModelErrorMessage() {
        #expect(CyclePresentation.watchLoadFailedHeadline == "Could not read saved data.")
    }
}
