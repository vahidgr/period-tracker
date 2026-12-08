import Synchronization
@testable import PeriodCore

/// Test double that records the event name of every sad-path log.
final class RecordingObservabilityService: ObservabilityService {
    private let recorded = Mutex<[String]>([])

    var events: [String] {
        recorded.withLock { $0 }
    }

    func logError(event: String, message: String) {
        recorded.withLock { $0.append(event) }
    }
}
