import Foundation

/// Temporary test files. Every file goes under one folder for the test run, which is removed when the test process exits.
/// Per-test removal is not enough: a background task can still write a file after its test has ended.
final class TemporaryFolders {
    private static let runRoot: URL = {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("PeriodCoreTests-\(UUID().uuidString)", isDirectory: true)
        atexit {
            try? FileManager.default.removeItem(at: TemporaryFolders.runRoot)
        }
        return root
    }()

    /// A new, empty folder for one file, and the file's URL inside it. The file itself is not created.
    func fileURL(named name: String = "period-log.json") -> URL {
        TemporaryFolders.runRoot
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
            .appendingPathComponent(name)
    }
}
