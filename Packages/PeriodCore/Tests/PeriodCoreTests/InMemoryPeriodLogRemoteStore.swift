import Synchronization
@testable import PeriodCore

/// Test double for the shared CloudKit copy. Failure injection lets each sync path be exercised without iCloud.
final class InMemoryPeriodLogRemoteStore: PeriodLogRemoteStore {
    struct State {
        var snapshot: PeriodLogSnapshot?
        var fetchError: PeriodLogRemoteError?
        var pushError: PeriodLogRemoteError?
        /// The next pushes throw `.conflict` this many times before succeeding.
        var pendingConflicts = 0
        /// When true, pushes report success but store nothing, so verification must fail.
        var ignoresPushes = false
        var pushCount = 0
    }

    private let state: Mutex<State>

    init(snapshot: PeriodLogSnapshot? = nil) {
        state = Mutex(State(snapshot: snapshot))
    }

    func configure(_ change: @Sendable (inout State) -> Void) {
        state.withLock { change(&$0) }
    }

    var snapshot: PeriodLogSnapshot? {
        state.withLock { $0.snapshot }
    }

    var pushCount: Int {
        state.withLock { $0.pushCount }
    }

    func fetch() async throws -> PeriodLogSnapshot? {
        try state.withLock { state in
            if let error = state.fetchError { throw error }
            return state.snapshot
        }
    }

    func push(_ snapshot: PeriodLogSnapshot) async throws {
        try state.withLock { state in
            state.pushCount += 1
            if let error = state.pushError { throw error }
            if state.pendingConflicts > 0 {
                state.pendingConflicts -= 1
                throw PeriodLogRemoteError.conflict
            }
            if !state.ignoresPushes { state.snapshot = snapshot }
        }
    }
}
