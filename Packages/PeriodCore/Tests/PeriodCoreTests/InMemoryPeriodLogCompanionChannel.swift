import Synchronization
@testable import PeriodCore

/// Test double for the WatchConnectivity channel. Tests deliver snapshots as if the companion had sent them and
/// can make sends fail.
final class InMemoryPeriodLogCompanionChannel: PeriodLogCompanionChannel {
    struct State {
        var activations = 0
        var sent: [PeriodLogSnapshot] = []
        var failSends = false
    }

    let received: AsyncStream<PeriodLogSnapshot>
    private let continuation: AsyncStream<PeriodLogSnapshot>.Continuation
    private let state = Mutex(State())

    init() {
        (received, continuation) = AsyncStream.makeStream(of: PeriodLogSnapshot.self)
    }

    var activations: Int {
        state.withLock { $0.activations }
    }

    var sent: [PeriodLogSnapshot] {
        state.withLock { $0.sent }
    }

    func configure(_ change: @Sendable (inout State) -> Void) {
        state.withLock { change(&$0) }
    }

    func activate() {
        state.withLock { $0.activations += 1 }
    }

    func send(_ snapshot: PeriodLogSnapshot) throws {
        try state.withLock { state in
            if state.failSends { throw PeriodLogRemoteError.unavailable("companion unreachable") }
            state.sent.append(snapshot)
        }
    }

    /// Simulates the companion sending `snapshot`.
    func deliver(_ snapshot: PeriodLogSnapshot) {
        continuation.yield(snapshot)
    }
}
