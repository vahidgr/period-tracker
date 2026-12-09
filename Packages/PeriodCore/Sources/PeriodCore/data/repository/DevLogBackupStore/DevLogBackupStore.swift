#if DEBUG
import Foundation

/// Holds the saved log as it was before the first DEBUG cycle pick, so Live can restore it. Lives in the same
/// folder as `period-log.json` and exists only in DEBUG builds.
struct DevLogBackupStore: Sendable {
    let fileURL: URL

    /// - Parameter repositoryURL: The `period-log.json` file this backup belongs to.
    init(repositoryURL: URL) {
        fileURL = repositoryURL.deletingLastPathComponent().appendingPathComponent("period-log.dev-backup.json")
    }

    var exists: Bool {
        FileManager.default.fileExists(atPath: fileURL.path)
    }

    func save(_ log: PeriodLog) throws {
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try JSONEncoder().encode(log).write(to: fileURL, options: .atomic)
    }

    func load() throws -> PeriodLog {
        try JSONDecoder().decode(PeriodLog.self, from: Data(contentsOf: fileURL))
    }

    func delete() throws {
        try FileManager.default.removeItem(at: fileURL)
    }
}
#endif
