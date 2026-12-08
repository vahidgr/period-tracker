import Foundation
import Testing
@testable import PeriodCore

@Suite struct PeriodLogRepositoryTests {
    let calendar = Calendar(identifier: .gregorian)

    func temporaryFile() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathComponent("period-log.json")
    }

    @Test func loadReturnsEmptyLogWhenFileMissing() throws {
        let repository = PeriodLogRepository(fileURL: temporaryFile())
        #expect(try repository.load() == PeriodLog())
    }

    @Test func saveThenLoadRoundTrips() throws {
        let url = temporaryFile()
        let repository = PeriodLogRepository(fileURL: url)
        var log = PeriodLog()
        log.logStart(on: Date(timeIntervalSince1970: 1_700_000_000), calendar: calendar)
        try repository.save(log)
        #expect(try repository.load() == log)
        try? FileManager.default.removeItem(at: url.deletingLastPathComponent())
    }

    @Test func loadThrowsOnCorruptFile() throws {
        let url = temporaryFile()
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: url)
        let repository = PeriodLogRepository(fileURL: url)
        #expect(throws: (any Error).self) { try repository.load() }
        try? FileManager.default.removeItem(at: url.deletingLastPathComponent())
    }

    @Test func loadReturnsEmptyLogWithoutLoggingWhenFileMissing() throws {
        let observability = RecordingObservabilityService()
        let repository = PeriodLogRepository(fileURL: temporaryFile(), observability: observability)
        _ = try repository.load()
        #expect(observability.events.isEmpty)
    }

    @Test func successfulLoadAndSaveLogNothing() throws {
        let observability = RecordingObservabilityService()
        let url = temporaryFile()
        let repository = PeriodLogRepository(fileURL: url, observability: observability)
        try repository.save(PeriodLog(starts: [Date(timeIntervalSince1970: 1_700_000_000)]))
        _ = try repository.load()
        #expect(observability.events.isEmpty)
        try? FileManager.default.removeItem(at: url.deletingLastPathComponent())
    }

    @Test func corruptFileLogsLoadFailure() throws {
        let observability = RecordingObservabilityService()
        let url = temporaryFile()
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: url)
        let repository = PeriodLogRepository(fileURL: url, observability: observability)
        #expect(throws: (any Error).self) { try repository.load() }
        #expect(observability.events == ["repository.load.failed"])
        try? FileManager.default.removeItem(at: url.deletingLastPathComponent())
    }

    @Test func failedSaveLogsSaveFailure() throws {
        let observability = RecordingObservabilityService()
        // A regular file where the parent directory should be makes the save fail.
        let blocker = temporaryFile()
        try FileManager.default.createDirectory(at: blocker.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("blocker".utf8).write(to: blocker)
        let repository = PeriodLogRepository(
            fileURL: blocker.appendingPathComponent("period-log.json"),
            observability: observability
        )
        #expect(throws: (any Error).self) { try repository.save(PeriodLog()) }
        #expect(observability.events == ["repository.save.failed"])
        try? FileManager.default.removeItem(at: blocker.deletingLastPathComponent())
    }

    @Test func defaultFileURLFallsBackWhenNoAppGroup() {
        let url = PeriodLogRepository.defaultFileURL(appGroupID: nil)
        #expect(url.lastPathComponent == "period-log.json")
    }
}
