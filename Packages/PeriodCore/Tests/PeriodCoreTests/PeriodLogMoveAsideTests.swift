import Foundation
import Testing
@testable import PeriodCore

@Suite struct PeriodLogMoveAsideTests {
    let temporary = TemporaryFolders()
    let calendar = Calendar(identifier: .gregorian)
    let unreadable = Data("not json".utf8)

    /// 5 January 2026, 09:07:03 in the test calendar. Single digits check the zero padding.
    var morning: Date {
        calendar.date(from: DateComponents(year: 2026, month: 1, day: 5, hour: 9, minute: 7, second: 3))!
    }

    func writeUnreadableFile(_ url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try unreadable.write(to: url)
    }

    func setPermissions(_ url: URL, _ mode: Int) throws {
        try FileManager.default.setAttributes([.posixPermissions: mode], ofItemAtPath: url.path)
    }

    @Test func missingFileReturnsNilAndCreatesNothing() throws {
        let url = temporary.fileURL()
        let repository = PeriodLogRepository(fileURL: url)
        let moved = try repository.moveUnreadableFileAside(now: morning, calendar: calendar)
        #expect(moved == nil)
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    @Test func unreadableFileIsRenamedWithItsBytesKept() throws {
        let url = temporary.fileURL()
        try writeUnreadableFile(url)
        let observability = RecordingObservabilityService()
        let repository = PeriodLogRepository(fileURL: url, observability: observability)

        let moved = try #require(try repository.moveUnreadableFileAside(now: morning, calendar: calendar))

        #expect(moved.lastPathComponent == "period-log.unreadable-20260105-090703.json")
        #expect(moved.deletingLastPathComponent() == url.deletingLastPathComponent())
        #expect(!FileManager.default.fileExists(atPath: url.path))
        #expect(try Data(contentsOf: moved) == unreadable)
        #expect(observability.events.isEmpty)
    }

    @Test func secondCallAtTheSameTimePicksANewName() throws {
        let url = temporary.fileURL()
        let repository = PeriodLogRepository(fileURL: url)
        try writeUnreadableFile(url)
        let first = try #require(try repository.moveUnreadableFileAside(now: morning, calendar: calendar))

        try writeUnreadableFile(url)
        let second = try #require(try repository.moveUnreadableFileAside(now: morning, calendar: calendar))

        #expect(first.lastPathComponent == "period-log.unreadable-20260105-090703.json")
        #expect(second.lastPathComponent == "period-log.unreadable-20260105-090703-2.json")
        #expect(try Data(contentsOf: first) == unreadable)
        #expect(try Data(contentsOf: second) == unreadable)
    }

    @Test func renameFailureThrowsLogsAndKeepsTheFile() throws {
        let url = temporary.fileURL()
        try writeUnreadableFile(url)
        let folder = url.deletingLastPathComponent()
        let observability = RecordingObservabilityService()
        let repository = PeriodLogRepository(fileURL: url, observability: observability)
        // A read-only folder lets the file be read but not renamed.
        try setPermissions(folder, 0o500)
        defer { try? setPermissions(folder, 0o755) }

        #expect(throws: (any Error).self) {
            try repository.moveUnreadableFileAside(now: morning, calendar: calendar)
        }
        #expect(observability.events == ["repository.moveAside.failed"])
        #expect(try Data(contentsOf: url) == unreadable)
    }
}
