import Foundation

/// A period log together with the time it last changed. Sync uses `updatedAt` to decide which copy is newer.
public struct PeriodLogSnapshot: Codable, Equatable, Sendable {
    public let log: PeriodLog
    public let updatedAt: Date

    public init(log: PeriodLog, updatedAt: Date) {
        self.log = log
        self.updatedAt = updatedAt
    }

    /// The state of a device that has never logged or synced. Any real snapshot is newer than this.
    public static let empty = PeriodLogSnapshot(log: PeriodLog(), updatedAt: .distantPast)
}
