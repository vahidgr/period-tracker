/// Why the device copy and the remote copy of the period log disagreed.
public enum PeriodLogMismatch: String, Equatable, Sendable {
    /// No remote copy exists yet.
    case remoteMissing
    /// The remote copy changed after the device copy.
    case localOlder
    /// The device copy changed after the remote copy.
    case remoteOlder
    /// Both copies carry the same time but different logs. The remote copy wins so every device converges.
    case sameTimeDifferentLog
}
