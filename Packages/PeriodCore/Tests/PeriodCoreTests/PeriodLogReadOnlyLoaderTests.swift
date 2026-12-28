import Foundation
import Testing
@testable import PeriodCore

@Suite struct PeriodLogReadOnlyLoaderTests {
    let temporary = TemporaryFolders()

    @Test func returnsTheSavedLogWithoutLogging() throws {
        let repository = PeriodLogRepository(fileURL: temporary.fileURL())
        let start = Date(timeIntervalSinceReferenceDate: 100)
        try repository.save(PeriodLogSnapshot(log: PeriodLog(starts: [start]), updatedAt: start))
        let observability = RecordingObservabilityService()

        let log = PeriodLogReadOnlyLoader.load(from: repository, observability: observability)

        #expect(log.starts == [start])
        #expect(observability.events.isEmpty)
    }

    @Test func unreadableFileReturnsAnEmptyLogAndLogsTheFailure() throws {
        let repository = PeriodLogRepository(fileURL: temporary.fileURL())
        try FileManager.default.createDirectory(
            at: repository.fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try Data("broken".utf8).write(to: repository.fileURL)
        let observability = RecordingObservabilityService()

        let log = PeriodLogReadOnlyLoader.load(from: repository, observability: observability)

        #expect(log.starts.isEmpty)
        #expect(observability.events == ["widget.load.failed"])
    }
}
