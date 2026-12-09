#if DEBUG
import Foundation
import Testing
@testable import PeriodCore

/// The backup file the DEBUG cycle picks use to hold the saved log. Sad paths are checked here as thrown errors;
/// `PeriodTrackerModel` logs them (see DevCycleWriteTests).
@Suite struct DevLogBackupStoreTests {
    func temporaryStore() -> DevLogBackupStore {
        DevLogBackupStore(repositoryURL: FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathComponent("period-log.json"))
    }

    func setPermissions(_ url: URL, _ mode: Int) throws {
        try FileManager.default.setAttributes([.posixPermissions: mode], ofItemAtPath: url.path)
    }

    func setLocked(_ url: URL, _ locked: Bool) throws {
        try FileManager.default.setAttributes([.immutable: locked], ofItemAtPath: url.path)
    }

    let log = PeriodLog(starts: [Date(timeIntervalSince1970: 1_767_225_600)])

    @Test func saveThenLoadReturnsTheSameLog() throws {
        let store = temporaryStore()
        try store.save(log)
        #expect(try store.load() == log)
    }

    @Test func loadWithNoFileThrows() {
        let store = temporaryStore()
        #expect(throws: (any Error).self) { try store.load() }
    }

    @Test func existsIsFalseBeforeSaveAndTrueAfter() throws {
        let store = temporaryStore()
        #expect(!store.exists)
        try store.save(log)
        #expect(store.exists)
    }

    @Test func deleteRemovesTheFile() throws {
        let store = temporaryStore()
        try store.save(log)
        try store.delete()
        #expect(!store.exists)
    }

    @Test func deleteWhenAbsentThrows() {
        let store = temporaryStore()
        #expect(throws: (any Error).self) { try store.delete() }
    }

    @Test(.enabled(if: PermissionTestGate.canEnforcePermissions)) func saveIntoUnwritableFolderThrows() throws {
        let store = temporaryStore()
        let folder = store.fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try setPermissions(folder, 0o555)
        defer { try? setPermissions(folder, 0o755) }
        #expect(throws: (any Error).self) { try store.save(log) }
        #expect(!store.exists)
    }

    @Test(.enabled(if: PermissionTestGate.canEnforcePermissions)) func loadFromUnreadableFileThrows() throws {
        let store = temporaryStore()
        try store.save(log)
        try setPermissions(store.fileURL, 0o000)
        defer { try? setPermissions(store.fileURL, 0o600) }
        #expect(throws: (any Error).self) { try store.load() }
    }

    @Test(.enabled(if: PermissionTestGate.canEnforcePermissions)) func deleteOfLockedFileThrows() throws {
        let store = temporaryStore()
        try store.save(log)
        try setLocked(store.fileURL, true)
        defer { try? setLocked(store.fileURL, false) }
        #expect(throws: (any Error).self) { try store.delete() }
        #expect(store.exists)
    }
}
#endif
