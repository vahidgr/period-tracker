import Foundation
import OSLog

/// Records sad-path events (thrown errors and failed operations).
public protocol ObservabilityService: Sendable {
    /// Logs a failed operation. `event` is a short dotted name such as `repository.save.failed`;
    /// `message` is the error description. Never pass user data.
    func logError(event: String, message: String)
}

/// Production implementation backed by OSLog's `Logger`.
public struct OSLogObservabilityService: ObservabilityService {
    private let logger: Logger

    /// - Parameter category: OSLog category for the area emitting events, such as `storage` or `viewModel`.
    public init(category: String) {
        self.logger = Logger(subsystem: "PeriodCore", category: category)
    }

    public func logError(event: String, message: String) {
        logger.error("\(event, privacy: .public): \(message, privacy: .public)")
    }
}
