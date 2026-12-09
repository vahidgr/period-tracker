import Foundation
import Testing
@testable import PeriodCore

@Suite struct PeriodLogSynchronizerTests {
    let earlier = Date(timeIntervalSince1970: 1_000)
    let later = Date(timeIntervalSince1970: 2_000)
    let start = Date(timeIntervalSince1970: 500)
    let other = Date(timeIntervalSince1970: 700)

    func temporaryFile() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathComponent("period-log.json")
    }

    func makeSynchronizer(
        repository: PeriodLogRepository,
        remote: InMemoryPeriodLogRemoteStore,
        observability: RecordingObservabilityService,
        maxAttempts: Int = 3
    ) -> PeriodLogSynchronizer {
        PeriodLogSynchronizer(
            repository: repository,
            remote: remote,
            observability: observability,
            maxAttempts: maxAttempts
        )
    }

    @Test func matchingCopiesAreLeftAloneWithoutLogging() async throws {
        let repository = PeriodLogRepository(fileURL: temporaryFile())
        let local = PeriodLogSnapshot(log: PeriodLog(starts: [start]), updatedAt: earlier)
        try repository.save(local)
        let remote = InMemoryPeriodLogRemoteStore(snapshot: PeriodLogSnapshot(log: local.log, updatedAt: later))
        let observability = RecordingObservabilityService()

        let agreed = try await makeSynchronizer(repository: repository, remote: remote, observability: observability)
            .synchronize()

        #expect(agreed.log == local.log)
        #expect(remote.pushCount == 0)
        #expect(observability.events.isEmpty)
    }

    @Test func newerRemoteIsAdoptedAndTheMismatchIsLogged() async throws {
        let repository = PeriodLogRepository(fileURL: temporaryFile())
        try repository.save(PeriodLogSnapshot(log: PeriodLog(starts: [start]), updatedAt: earlier))
        let remoteLog = PeriodLog(starts: [start, other])
        let remote = InMemoryPeriodLogRemoteStore(snapshot: PeriodLogSnapshot(log: remoteLog, updatedAt: later))
        let observability = RecordingObservabilityService()

        let agreed = try await makeSynchronizer(repository: repository, remote: remote, observability: observability)
            .synchronize()

        #expect(agreed.log == remoteLog)
        #expect(try repository.load() == remoteLog)
        #expect(remote.pushCount == 0)
        #expect(observability.events == ["sync.mismatch"])
    }

    @Test func newerLocalIsPushedAndTheMismatchIsLogged() async throws {
        let repository = PeriodLogRepository(fileURL: temporaryFile())
        let localLog = PeriodLog()
        try repository.save(PeriodLogSnapshot(log: localLog, updatedAt: later))
        let remote = InMemoryPeriodLogRemoteStore(snapshot: PeriodLogSnapshot(log: PeriodLog(starts: [start]), updatedAt: earlier))
        let observability = RecordingObservabilityService()

        let agreed = try await makeSynchronizer(repository: repository, remote: remote, observability: observability)
            .synchronize()

        #expect(agreed.log == localLog)
        #expect(remote.snapshot?.log == localLog)
        #expect(observability.events == ["sync.mismatch"])
    }

    @Test func missingRemoteIsSeededFromTheDevice() async throws {
        let repository = PeriodLogRepository(fileURL: temporaryFile())
        let localLog = PeriodLog(starts: [start])
        try repository.save(PeriodLogSnapshot(log: localLog, updatedAt: earlier))
        let remote = InMemoryPeriodLogRemoteStore()
        let observability = RecordingObservabilityService()

        _ = try await makeSynchronizer(repository: repository, remote: remote, observability: observability).synchronize()

        #expect(remote.snapshot?.log == localLog)
        #expect(observability.events == ["sync.mismatch"])
    }

    @Test func noDataOnEitherSideIsInSync() async throws {
        let repository = PeriodLogRepository(fileURL: temporaryFile())
        let remote = InMemoryPeriodLogRemoteStore()
        let observability = RecordingObservabilityService()

        let agreed = try await makeSynchronizer(repository: repository, remote: remote, observability: observability)
            .synchronize()

        #expect(agreed.log == PeriodLog())
        #expect(remote.pushCount == 0)
        #expect(observability.events.isEmpty)
    }

    @Test func fetchFailureIsLoggedAndThrownAndLeavesTheDeviceCopyUnchanged() async throws {
        let repository = PeriodLogRepository(fileURL: temporaryFile())
        let localLog = PeriodLog(starts: [start])
        try repository.save(PeriodLogSnapshot(log: localLog, updatedAt: earlier))
        let remote = InMemoryPeriodLogRemoteStore()
        remote.configure { $0.fetchError = .unavailable("offline") }
        let observability = RecordingObservabilityService()

        await #expect(throws: PeriodLogRemoteError.unavailable("offline")) {
            try await makeSynchronizer(repository: repository, remote: remote, observability: observability).synchronize()
        }

        #expect(observability.events == ["sync.fetch.failed"])
        #expect(try repository.load() == localLog)
    }

    @Test func pushFailureIsLoggedAndThrown() async throws {
        let repository = PeriodLogRepository(fileURL: temporaryFile())
        try repository.save(PeriodLogSnapshot(log: PeriodLog(starts: [start]), updatedAt: later))
        let remote = InMemoryPeriodLogRemoteStore()
        remote.configure { $0.pushError = .unavailable("quota") }
        let observability = RecordingObservabilityService()

        await #expect(throws: PeriodLogRemoteError.unavailable("quota")) {
            try await makeSynchronizer(repository: repository, remote: remote, observability: observability).synchronize()
        }

        #expect(observability.events == ["sync.mismatch", "sync.push.failed"])
    }

    @Test func conflictIsRetriedUntilThePushSucceeds() async throws {
        let repository = PeriodLogRepository(fileURL: temporaryFile())
        let localLog = PeriodLog(starts: [start])
        try repository.save(PeriodLogSnapshot(log: localLog, updatedAt: later))
        let remote = InMemoryPeriodLogRemoteStore()
        remote.configure { $0.pendingConflicts = 1 }
        let observability = RecordingObservabilityService()

        let agreed = try await makeSynchronizer(repository: repository, remote: remote, observability: observability)
            .synchronize()

        #expect(agreed.log == localLog)
        #expect(remote.snapshot?.log == localLog)
        #expect(observability.events == ["sync.mismatch", "sync.conflict", "sync.mismatch"])
    }

    @Test func conflictThatNeverClearsThrowsAfterTheLastAttempt() async throws {
        let repository = PeriodLogRepository(fileURL: temporaryFile())
        try repository.save(PeriodLogSnapshot(log: PeriodLog(starts: [start]), updatedAt: later))
        let remote = InMemoryPeriodLogRemoteStore()
        remote.configure { $0.pendingConflicts = 10 }
        let observability = RecordingObservabilityService()

        await #expect(throws: PeriodLogRemoteError.conflict) {
            try await makeSynchronizer(repository: repository, remote: remote, observability: observability, maxAttempts: 2)
                .synchronize()
        }

        #expect(observability.events.filter { $0 == "sync.conflict" }.count == 2)
    }

    @Test func copiesThatStillDifferAfterTheFixAreLoggedAndThrown() async throws {
        let repository = PeriodLogRepository(fileURL: temporaryFile())
        try repository.save(PeriodLogSnapshot(log: PeriodLog(starts: [start]), updatedAt: later))
        let remote = InMemoryPeriodLogRemoteStore()
        remote.configure { $0.ignoresPushes = true }
        let observability = RecordingObservabilityService()

        await #expect(throws: PeriodLogSyncError.verificationFailed) {
            try await makeSynchronizer(repository: repository, remote: remote, observability: observability).synchronize()
        }

        #expect(observability.events == ["sync.mismatch", "sync.verify.failed"])
    }

    @Test func failureToSaveAdoptedRemoteIsLoggedAndThrown() async throws {
        let blocker = temporaryFile().deletingLastPathComponent()
        try FileManager.default.createDirectory(at: blocker.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("blocker".utf8).write(to: blocker)
        let repository = PeriodLogRepository(
            fileURL: blocker.appendingPathComponent("period-log.json"),
            observability: RecordingObservabilityService()
        )
        let remote = InMemoryPeriodLogRemoteStore(snapshot: PeriodLogSnapshot(log: PeriodLog(starts: [start]), updatedAt: later))
        let observability = RecordingObservabilityService()

        await #expect(throws: (any Error).self) {
            try await makeSynchronizer(repository: repository, remote: remote, observability: observability).synchronize()
        }

        #expect(observability.events == ["sync.mismatch", "sync.save.failed"])
        try? FileManager.default.removeItem(at: blocker)
    }
}
