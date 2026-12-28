import Foundation
import Testing
@testable import PeriodCore

@Suite struct CompanionOutboxTests {
    func snapshot(updatedAt seconds: TimeInterval) -> PeriodLogSnapshot {
        PeriodLogSnapshot(
            log: PeriodLog(starts: [Date(timeIntervalSinceReferenceDate: 0)]),
            updatedAt: Date(timeIntervalSinceReferenceDate: seconds)
        )
    }

    @Test func activeSessionSendsImmediately() {
        var outbox = CompanionOutbox()
        let first = snapshot(updatedAt: 10)

        #expect(outbox.submit(first, sessionIsActivated: true) == .send(first))
        #expect(outbox.waiting == nil)
    }

    @Test func inactiveSessionKeepsTheSnapshotInsteadOfSending() {
        var outbox = CompanionOutbox()
        let first = snapshot(updatedAt: 10)

        #expect(outbox.submit(first, sessionIsActivated: false) == .wait)
        #expect(outbox.waiting == first)
    }

    @Test func takeWaitingReturnsTheWaitingSnapshotOnlyOnce() {
        var outbox = CompanionOutbox()
        let first = snapshot(updatedAt: 10)
        _ = outbox.submit(first, sessionIsActivated: false)

        #expect(outbox.takeWaiting() == first)
        #expect(outbox.takeWaiting() == nil)
    }

    @Test func takeWaitingWithNothingWaitingReturnsNil() {
        var outbox = CompanionOutbox()

        #expect(outbox.takeWaiting() == nil)
    }

    @Test func newerWaitingSnapshotReplacesTheOlderOne() {
        var outbox = CompanionOutbox()
        let older = snapshot(updatedAt: 10)
        let newer = snapshot(updatedAt: 20)
        _ = outbox.submit(older, sessionIsActivated: false)
        _ = outbox.submit(newer, sessionIsActivated: false)

        #expect(outbox.takeWaiting() == newer)
    }

    @Test func sendingWhileActiveDropsAnEarlierWaitingSnapshot() {
        var outbox = CompanionOutbox()
        let waiting = snapshot(updatedAt: 10)
        let current = snapshot(updatedAt: 20)
        _ = outbox.submit(waiting, sessionIsActivated: false)

        #expect(outbox.submit(current, sessionIsActivated: true) == .send(current))
        #expect(outbox.takeWaiting() == nil)
    }
}
