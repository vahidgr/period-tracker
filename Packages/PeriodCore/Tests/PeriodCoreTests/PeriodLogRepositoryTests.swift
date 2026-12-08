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

    @Test func defaultFileURLFallsBackWhenNoAppGroup() {
        let url = PeriodLogRepository.defaultFileURL(appGroupID: nil)
        #expect(url.lastPathComponent == "period-log.json")
    }
}
