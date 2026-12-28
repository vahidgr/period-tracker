import Foundation
import Testing
@testable import PeriodCore

@MainActor
@Suite struct PeriodTrackerCompanionTests {
    let temporary = TemporaryFolders()
    let calendar = Calendar(identifier: .gregorian)

    func temporaryRepository() -> PeriodLogRepository {
        PeriodLogRepository(fileURL: temporary.fileURL())
    }

    nonisolated func day(_ d: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 1, day: d, hour: 10))!
    }

    @Test func localChangesAreSentToTheCompanion() {
        let channel = InMemoryPeriodLogCompanionChannel()
        let model = PeriodTrackerModel(repository: temporaryRepository(), calendar: calendar, now: { self.day(5) })
        model.startCompanionSync(channel)

        model.logPeriodStartToday()

        #expect(channel.sent.count == 1)
        #expect(channel.sent.last?.log == model.log)
    }

    @Test func startingTheCompanionTwiceActivatesItOnce() {
        let channel = InMemoryPeriodLogCompanionChannel()
        let model = PeriodTrackerModel(repository: temporaryRepository(), calendar: calendar, now: { self.day(5) })
        model.startCompanionSync(channel)
        model.startCompanionSync(channel)
        #expect(channel.activations == 1)
    }

    @Test func newerCompanionSnapshotIsAdoptedByTheDevice() throws {
        let repository = temporaryRepository()
        let model = PeriodTrackerModel(repository: repository, calendar: calendar, now: { self.day(5) })
        let companion = PeriodLogSnapshot(log: PeriodLog(starts: [self.day(3)]), updatedAt: self.day(9))

        model.receiveCompanion(companion)

        #expect(model.log == companion.log)
        #expect(try repository.load() == companion.log)
    }

    @Test func newerDeviceCopyIsSentBackToTheCompanion() throws {
        let channel = InMemoryPeriodLogCompanionChannel()
        let model = PeriodTrackerModel(repository: temporaryRepository(), calendar: calendar, now: { self.day(9) })
        model.startCompanionSync(channel)
        model.logPeriodStartToday()
        let stale = PeriodLogSnapshot(log: PeriodLog(), updatedAt: self.day(2))

        model.receiveCompanion(stale)

        #expect(model.log.starts.count == 1)
        #expect(channel.sent.last?.log == model.log)
    }

    @Test func failedCompanionSendDoesNotStopTheLocalSave() throws {
        let repository = temporaryRepository()
        let channel = InMemoryPeriodLogCompanionChannel()
        channel.configure { $0.failSends = true }
        let model = PeriodTrackerModel(repository: repository, calendar: calendar, now: { self.day(5) })
        model.startCompanionSync(channel)

        model.logPeriodStartToday()

        #expect(model.errorMessage == nil)
        #expect(try repository.load().starts.count == 1)
        #expect(channel.sent.isEmpty)
    }

    @Test func snapshotDeliveredByTheCompanionReachesTheModel() async throws {
        let channel = InMemoryPeriodLogCompanionChannel()
        let model = PeriodTrackerModel(repository: temporaryRepository(), calendar: calendar, now: { self.day(5) })
        model.startCompanionSync(channel)
        let companion = PeriodLogSnapshot(log: PeriodLog(starts: [self.day(4)]), updatedAt: self.day(9))

        channel.deliver(companion)
        for _ in 0..<500 where model.log != companion.log {
            await Task.yield()
        }

        #expect(model.log == companion.log)
    }

    /// iCloud is the source of truth: a companion snapshot older than the iCloud copy must not leave the device on
    /// its own copy. The device ends on the iCloud copy.
    @Test func companionAdoptionDefersToANewerICloudCopy() async throws {
        let repository = temporaryRepository()
        let remote = InMemoryPeriodLogRemoteStore(snapshot: PeriodLogSnapshot(log: PeriodLog(starts: [self.day(7)]), updatedAt: self.day(8)))
        let model = PeriodTrackerModel(
            repository: repository,
            synchronizer: PeriodLogSynchronizer(repository: repository, remote: remote),
            calendar: calendar,
            now: { self.day(5) }
        )
        // Newer than the device copy (empty), but older than the iCloud copy.
        let companion = PeriodLogSnapshot(log: PeriodLog(starts: [self.day(3)]), updatedAt: self.day(6))

        model.receiveCompanion(companion)
        for _ in 0..<500 where model.log != remote.snapshot?.log {
            await Task.yield()
        }

        #expect(model.log == PeriodLog(starts: [self.day(7)]))
        #expect(try repository.load() == PeriodLog(starts: [self.day(7)]))
        #expect(remote.snapshot?.log == PeriodLog(starts: [self.day(7)]))
    }

    /// An adopted companion snapshot that is newer than iCloud is pushed to iCloud, so iCloud holds it too.
    @Test func adoptedCompanionSnapshotIsPushedToICloud() async throws {
        let repository = temporaryRepository()
        let remote = InMemoryPeriodLogRemoteStore()
        let model = PeriodTrackerModel(
            repository: repository,
            synchronizer: PeriodLogSynchronizer(repository: repository, remote: remote),
            calendar: calendar,
            now: { self.day(5) }
        )
        let companion = PeriodLogSnapshot(log: PeriodLog(starts: [self.day(4)]), updatedAt: self.day(6))

        model.receiveCompanion(companion)
        for _ in 0..<500 where remote.snapshot?.log != companion.log {
            await Task.yield()
        }

        #expect(remote.snapshot?.log == companion.log)
        #expect(model.log == companion.log)
    }
}
