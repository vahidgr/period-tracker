import Foundation

/// Failures reported by a `PeriodLogRemoteStore`.
public enum PeriodLogRemoteError: LocalizedError, Equatable, Sendable {
    /// The stored copy changed since it was read. The caller should fetch again and reconcile.
    case conflict
    /// The store could not be reached or returned unreadable data. The message never contains user data.
    case unavailable(String)

    public var errorDescription: String? {
        switch self {
        case .conflict:
            "The shared period log changed while it was being synced."
        case let .unavailable(message):
            message
        }
    }
}
