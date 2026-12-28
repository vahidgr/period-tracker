/// Decides when a snapshot can be sent to the companion and holds the newest one until the session is active.
///
/// The companion keeps only the latest application context, so a waiting snapshot is replaced by a newer one.
/// Pure value logic so the rule is testable without WatchConnectivity.
public struct CompanionOutbox: Sendable, Equatable {
    /// What the caller should do with the snapshot it submitted.
    public enum Step: Sendable, Equatable {
        /// The session is active; send this snapshot now.
        case send(PeriodLogSnapshot)
        /// The session is not active yet; the snapshot is kept until `takeWaiting()` returns it.
        case wait
    }

    /// The newest snapshot submitted while the session was not active, if any.
    public private(set) var waiting: PeriodLogSnapshot?

    public init() {}

    /// Submits a snapshot to send. While the session is not active it is kept as the waiting snapshot.
    /// When the session is active, any waiting snapshot is dropped because this newer one supersedes it.
    public mutating func submit(_ snapshot: PeriodLogSnapshot, sessionIsActivated: Bool) -> Step {
        guard sessionIsActivated else {
            waiting = snapshot
            return .wait
        }
        waiting = nil
        return .send(snapshot)
    }

    /// Returns the waiting snapshot once, to send when the session activates. Returns nil when nothing is waiting.
    public mutating func takeWaiting() -> PeriodLogSnapshot? {
        defer { waiting = nil }
        return waiting
    }
}
