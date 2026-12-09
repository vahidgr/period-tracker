import Foundation
import Testing
@testable import PeriodCore

@Suite struct PeriodLogCompanionMessageTests {
    let snapshot = PeriodLogSnapshot(
        log: PeriodLog(starts: [Date(timeIntervalSince1970: 500)]),
        updatedAt: Date(timeIntervalSince1970: 1_000)
    )

    @Test func snapshotRoundTripsThroughTheContext() throws {
        let context = try PeriodLogCompanionMessage.context(for: snapshot)
        #expect(try PeriodLogCompanionMessage.snapshot(from: context) == snapshot)
    }

    @Test func contextWithoutTheSnapshotThrowsMissingSnapshot() {
        #expect(throws: PeriodLogCompanionError.missingSnapshot) {
            try PeriodLogCompanionMessage.snapshot(from: [:])
        }
    }

    @Test func unreadableSnapshotThrowsUnreadableSnapshot() {
        let context: [String: Any] = [PeriodLogCompanionMessage.contextKey: Data("not json".utf8)]
        #expect(throws: PeriodLogCompanionError.unreadableSnapshot) {
            try PeriodLogCompanionMessage.snapshot(from: context)
        }
    }
}
