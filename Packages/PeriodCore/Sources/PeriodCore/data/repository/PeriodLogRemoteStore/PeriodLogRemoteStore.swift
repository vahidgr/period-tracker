/// Holds the one shared copy of the period log that every device syncs against.
public protocol PeriodLogRemoteStore: Sendable {
    /// Returns the stored snapshot, or `nil` when none has been pushed yet.
    func fetch() async throws -> PeriodLogSnapshot?

    /// Replaces the stored snapshot. Throws `PeriodLogRemoteError.conflict` when the stored copy changed after
    /// the caller last read it.
    func push(_ snapshot: PeriodLogSnapshot) async throws
}
