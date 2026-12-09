/// What sync must do to make the device copy and the remote copy agree.
public enum PeriodLogSyncDecision: Equatable, Sendable {
    /// Both copies already hold the same log.
    case inSync
    /// The device must adopt this remote snapshot.
    case useRemote(PeriodLogMismatch, PeriodLogSnapshot)
    /// The remote copy must be replaced with the device snapshot.
    case useLocal(PeriodLogMismatch)
}
