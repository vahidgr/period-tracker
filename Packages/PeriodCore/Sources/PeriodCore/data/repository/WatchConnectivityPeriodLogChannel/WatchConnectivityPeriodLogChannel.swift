#if os(iOS) || os(watchOS)
import Foundation
import WatchConnectivity

/// WatchConnectivity transport for the period log. Uses the application context, which keeps only the latest
/// snapshot and delivers it when the other device next runs.
public final class WatchConnectivityPeriodLogChannel: NSObject, PeriodLogCompanionChannel, WCSessionDelegate,
    @unchecked Sendable
{
    public let received: AsyncStream<PeriodLogSnapshot>
    private let continuation: AsyncStream<PeriodLogSnapshot>.Continuation
    private let observability: any ObservabilityService

    public init(observability: any ObservabilityService = OSLogObservabilityService(category: "companion")) {
        (received, continuation) = AsyncStream.makeStream(of: PeriodLogSnapshot.self)
        self.observability = observability
        super.init()
    }

    public func activate() {
        guard WCSession.isSupported() else {
            observability.logError(event: "sync.companion.unsupported", message: "WatchConnectivity is not supported.")
            return
        }
        let session = WCSession.default
        session.delegate = self
        session.activate()
    }

    public func send(_ snapshot: PeriodLogSnapshot) throws {
        do {
            let context = try PeriodLogCompanionMessage.context(for: snapshot)
            try WCSession.default.updateApplicationContext(context)
        } catch {
            observability.logError(event: "sync.companion.failed", message: error.localizedDescription)
            throw error
        }
    }

    public func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        if let error {
            observability.logError(event: "sync.companion.failed", message: error.localizedDescription)
            return
        }
        // A session with no context yet is normal: nothing has been sent. Only a context that exists is applied.
        let context = session.receivedApplicationContext
        if activationState == .activated, !context.isEmpty {
            handle(context: context)
        }
    }

    public func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        handle(context: applicationContext)
    }

    /// Decodes a received context and yields it to `received`. Unreadable contexts are logged and dropped.
    func handle(context: [String: Any]) {
        do {
            continuation.yield(try PeriodLogCompanionMessage.snapshot(from: context))
        } catch {
            observability.logError(event: "sync.companion.failed", message: error.localizedDescription)
        }
    }

    #if os(iOS)
    public func sessionDidBecomeInactive(_ session: WCSession) {}

    public func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }
    #endif
}
#endif
