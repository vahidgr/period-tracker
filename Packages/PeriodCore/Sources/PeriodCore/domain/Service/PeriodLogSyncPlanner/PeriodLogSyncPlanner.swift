/// Decides which copy of the period log wins. Pure: performs no I/O.
public struct PeriodLogSyncPlanner: Sendable {
    public init() {}

    /// The newer copy wins. Equal logs are in sync whatever their timestamps.
    public func plan(local: PeriodLogSnapshot, remote: PeriodLogSnapshot?) -> PeriodLogSyncDecision {
        guard let remote else {
            return local.updatedAt == PeriodLogSnapshot.empty.updatedAt
                ? .inSync
                : .useLocal(.remoteMissing)
        }
        if remote.log == local.log { return .inSync }
        if remote.updatedAt > local.updatedAt { return .useRemote(.localOlder, remote) }
        if remote.updatedAt < local.updatedAt { return .useLocal(.remoteOlder) }
        return .useRemote(.sameTimeDifferentLog, remote)
    }
}
