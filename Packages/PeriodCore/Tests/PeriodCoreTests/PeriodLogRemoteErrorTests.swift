import Foundation
import Testing
@testable import PeriodCore

@Suite struct PeriodLogRemoteErrorTests {
    @Test func unavailableDescriptionCarriesTheStoreMessage() {
        #expect(PeriodLogRemoteError.unavailable("iCloud is not signed in.").localizedDescription == "iCloud is not signed in.")
    }

    @Test func conflictDescriptionSaysTheLogChanged() {
        #expect(PeriodLogRemoteError.conflict.localizedDescription.contains("changed"))
    }
}
