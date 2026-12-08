import Foundation

/// Stores the period log as a JSON file. Shared by app, watch, and widget
/// when they point at the same App Group container.
public struct PeriodLogRepository: Sendable {
    /// App Group shared by the iOS app, its widget, and the macOS app.
    public static let appGroupID = "group.devplaceholder.period-tracker"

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

    /// Returns an empty log when no file exists yet.
    public func load() throws -> PeriodLog {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return PeriodLog() }
        do {
            let data = try Data(contentsOf: fileURL)
            return try JSONDecoder().decode(PeriodLog.self, from: data)
        } catch {
            observability.logError(event: "repository.load.failed", message: error.localizedDescription)
            throw error
        }
    }

    public func save(_ log: PeriodLog) throws {
        do {
            let data = try JSONEncoder().encode(log)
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
