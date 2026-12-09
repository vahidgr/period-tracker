import Foundation

/// Stores the period log as a JSON snapshot (log plus last-change time). Shared by app, watch, and widget
/// when they point at the same App Group container.
public struct PeriodLogRepository: Sendable {
    /// App Group shared by the iOS app, its widget, and the macOS app.
    /// Must match the `com.apple.security.application-groups` entitlement of each target.
    public static let appGroupID = "group.vahidghanbarpour.periodtracker"

    public let fileURL: URL
    private let observability: any ObservabilityService

    public init(
        fileURL: URL,
        observability: any ObservabilityService = OSLogObservabilityService(category: "storage")
    ) {
        self.fileURL = fileURL
        self.observability = observability
    }

    /// Returns the App Group container file when available, otherwise a file in Application Support.
    public static func defaultFileURL(appGroupID: String?) -> URL {
        let fileManager = FileManager.default
        if let appGroupID,
           let container = fileManager.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) {
            return container.appendingPathComponent("period-log.json")
        }
        let support = (try? fileManager.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )) ?? fileManager.temporaryDirectory
        return support.appendingPathComponent("period-log.json")
    }

    /// Returns the log only. See `loadSnapshot()`.
    public func load() throws -> PeriodLog {
        try loadSnapshot().log
    }

    /// Returns an empty snapshot when no file exists yet. A legacy file that holds a bare log has no timestamp, so
    /// its file modification date is used instead.
    public func loadSnapshot() throws -> PeriodLogSnapshot {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return .empty }
        do {
            let data = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            if let snapshot = try? decoder.decode(PeriodLogSnapshot.self, from: data) {
                return snapshot
            }
            let log = try decoder.decode(PeriodLog.self, from: data)
            let modified = try? fileURL.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate
            return PeriodLogSnapshot(log: log, updatedAt: modified ?? .distantPast)
        } catch {
            observability.logError(event: "repository.load.failed", message: error.localizedDescription)
            throw error
        }
    }

    /// Saves the log as changed now.
    public func save(_ log: PeriodLog) throws {
        try save(PeriodLogSnapshot(log: log, updatedAt: Date()))
    }

    public func save(_ snapshot: PeriodLogSnapshot) throws {
        do {
            let data = try JSONEncoder().encode(snapshot)
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try data.write(to: fileURL, options: .atomic)
        } catch {
            observability.logError(event: "repository.save.failed", message: error.localizedDescription)
            throw error
        }
    }
}
