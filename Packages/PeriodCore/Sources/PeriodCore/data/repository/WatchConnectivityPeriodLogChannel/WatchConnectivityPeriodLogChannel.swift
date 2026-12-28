#if os(iOS) || os(watchOS)
import Foundation
import Synchronization
import WatchConnectivity

/// WatchConnectivity transport for the period log. Uses the application context, which keeps only the latest
/// snapshot and delivers it when the other device next runs.
///
/// A send made before the session is active is held in `CompanionOutbox` and sent when activation completes, so a
/// change made right after launch still reaches the other device.
public final class WatchConnectivityPeriodLogChannel: NSObject, PeriodLogCompanionChannel, WCSessionDelegate,
    @unchecked Sendable
{
    public let received: AsyncStream<PeriodLogSnapshot>
    private let continuation: AsyncStream<PeriodLogSnapshot>.Continuation
    private let observability: any ObservabilityService
    private let outbox = Mutex(CompanionOutbox())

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

    /// Sends now when the session is active. Otherwise the snapshot waits and is sent when activation completes.
    public func send(_ snapshot: PeriodLogSnapshot) throws {
        let step = outbox.withLock { $0.submit(snapshot, sessionIsActivated: WCSession.default.activationState == .activated) }
        switch step {
        case let .send(snapshot):
            try sendNow(snapshot)
        case .wait:
            observability.logError(
                event: "sync.companion.deferred",
                message: "Session not active yet; the snapshot is sent when it activates."
            )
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
        guard activationState == .activated else {
            observability.logError(
                event: "sync.companion.notActivated",
                message: "Activation finished in state \(activationState.rawValue)."
            )
            return
        }
        // Send the snapshot that waited for activation, if any. A failure here is logged; it is not retried.
        if let pending = outbox.withLock({ $0.takeWaiting() }) {
            try? sendNow(pending)
        }
        // A session with no context yet is normal: nothing has been sent. Only a context that exists is applied.
        let context = session.receivedApplicationContext
        if !context.isEmpty {
            handle(context: context)
        }
    }

    public func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        handle(context: applicationContext)
    }

    /// Writes the snapshot as the application context. Logs and rethrows a failure.
    private func sendNow(_ snapshot: PeriodLogSnapshot) throws {
        do {
            let context = try PeriodLogCompanionMessage.context(for: snapshot)
            try WCSession.default.updateApplicationContext(context)
        } catch {
            observability.logError(event: "sync.companion.failed", message: error.localizedDescription)
            throw error
        }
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
