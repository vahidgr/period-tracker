import Foundation
import Testing
@testable import PeriodCore

@Suite struct PeriodLogCompanionSynchronizerTests {
    let earlier = Date(timeIntervalSince1970: 1_000)
    let later = Date(timeIntervalSince1970: 2_000)
    let start = Date(timeIntervalSince1970: 500)
    let other = Date(timeIntervalSince1970: 700)

    func temporaryFile() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathComponent("period-log.json")
    }

    @Test func matchingLogsAreInSyncWithoutSaving() throws {
        let repository = PeriodLogRepository(fileURL: temporaryFile())
        let local = PeriodLogSnapshot(log: PeriodLog(starts: [start]), updatedAt: earlier)
        try repository.save(local)
        let observability = RecordingObservabilityService()

        let outcome = try PeriodLogCompanionSynchronizer(repository: repository, observability: observability)
            .receive(PeriodLogSnapshot(log: local.log, updatedAt: later))

        #expect(outcome == .inSync(local))
        #expect(observability.events.isEmpty)
    }

    @Test func newerCompanionIsAdoptedSavedAndLogged() throws {
        let repository = PeriodLogRepository(fileURL: temporaryFile())
        try repository.save(PeriodLogSnapshot(log: PeriodLog(starts: [start]), updatedAt: earlier))
        let companion = PeriodLogSnapshot(log: PeriodLog(starts: [start, other]), updatedAt: later)
        let observability = RecordingObservabilityService()

        let outcome = try PeriodLogCompanionSynchronizer(repository: repository, observability: observability)
            .receive(companion)

        #expect(outcome == .adopted(companion))
        #expect(try repository.loadSnapshot() == companion)
        #expect(observability.events == ["sync.mismatch"])
    }

    @Test func newerDeviceCopyIsKeptAndLogged() throws {
        let repository = PeriodLogRepository(fileURL: temporaryFile())
        let local = PeriodLogSnapshot(log: PeriodLog(starts: [start]), updatedAt: later)
        try repository.save(local)
        let observability = RecordingObservabilityService()

        let outcome = try PeriodLogCompanionSynchronizer(repository: repository, observability: observability)
            .receive(PeriodLogSnapshot(log: PeriodLog(), updatedAt: earlier))

        #expect(outcome == .keptLocal(local))
        #expect(try repository.loadSnapshot() == local)
        #expect(observability.events == ["sync.mismatch"])
    }

    @Test func failureToSaveAdoptedCompanionIsLoggedAndThrown() throws {
        let blocker = temporaryFile().deletingLastPathComponent()
        try FileManager.default.createDirectory(at: blocker.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("blocker".utf8).write(to: blocker)
        let repository = PeriodLogRepository(
            fileURL: blocker.appendingPathComponent("period-log.json"),
            observability: RecordingObservabilityService()
        )
        let observability = RecordingObservabilityService()

        #expect(throws: (any Error).self) {
            try PeriodLogCompanionSynchronizer(repository: repository, observability: observability)
                .receive(PeriodLogSnapshot(log: PeriodLog(starts: [start]), updatedAt: later))
        }

        #expect(observability.events == ["sync.mismatch", "sync.save.failed"])
        try? FileManager.default.removeItem(at: blocker)
    }
}
