import Foundation

/// The wire format for a snapshot sent between the iPhone and the Watch: JSON inside an application-context
/// dictionary under one key.
public enum PeriodLogCompanionMessage {
    public static let contextKey = "periodLogSnapshot"

    public static func context(for snapshot: PeriodLogSnapshot) throws -> [String: Any] {
        [contextKey: try JSONEncoder().encode(snapshot)]
    }

    public static func snapshot(from context: [String: Any]) throws -> PeriodLogSnapshot {
        guard let data = context[contextKey] as? Data else {
            throw PeriodLogCompanionError.missingSnapshot
        }
        do {
            return try JSONDecoder().decode(PeriodLogSnapshot.self, from: data)
        } catch {
            throw PeriodLogCompanionError.unreadableSnapshot
        }
    }
}

/// A companion message that could not be read. The message never contains user data.
public enum PeriodLogCompanionError: Error, Equatable, Sendable {
    case missingSnapshot
    case unreadableSnapshot
}
