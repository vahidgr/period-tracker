import Foundation

/// Makes the device copy and the remote copy of the period log agree.
///
/// Every mismatch is logged as `sync.mismatch` before it is fixed. After the fix the synchronizer reads both
/// copies back and logs `sync.verify.failed` if they still differ. Every failure is logged before it is thrown.
public struct PeriodLogSynchronizer: Sendable {
    private let repository: PeriodLogRepository
    private let remote: any PeriodLogRemoteStore
    private let planner: PeriodLogSyncPlanner
    private let observability: any ObservabilityService
    private let maxAttempts: Int

    public init(
        repository: PeriodLogRepository,
        remote: any PeriodLogRemoteStore,
        planner: PeriodLogSyncPlanner = PeriodLogSyncPlanner(),
        observability: any ObservabilityService = OSLogObservabilityService(category: "sync"),
        maxAttempts: Int = 3
    ) {
        self.repository = repository
        self.remote = remote
        self.planner = planner
        self.observability = observability
        self.maxAttempts = max(1, maxAttempts)
    }

    /// Returns the snapshot both copies now hold.
    public func synchronize() async throws -> PeriodLogSnapshot {
        for attempt in 1...maxAttempts {
            do {
                return try await reconcileOnce()
            } catch PeriodLogRemoteError.conflict {
                observability.logError(
                    event: "sync.conflict",
                    message: "Remote changed during push (attempt \(attempt) of \(maxAttempts))."
                )
            }
        }
        throw PeriodLogRemoteError.conflict
    }

    private func reconcileOnce() async throws -> PeriodLogSnapshot {
        let local = try repository.loadSnapshot()
        let remoteCopy = try await fetchRemote()
        let decision = planner.plan(local: local, remote: remoteCopy)

        let agreed: PeriodLogSnapshot
        switch decision {
        case .inSync:
            return local
        case let .useRemote(mismatch, snapshot):
            observability.logError(event: "sync.mismatch", message: "Device copy fixed from remote: \(mismatch.rawValue).")
            do {
                try repository.save(snapshot)
            } catch {
                observability.logError(event: "sync.save.failed", message: error.localizedDescription)
                throw error
            }
            agreed = snapshot
        case let .useLocal(mismatch):
            observability.logError(event: "sync.mismatch", message: "Remote copy fixed from device: \(mismatch.rawValue).")
            do {
                try await remote.push(local)
            } catch PeriodLogRemoteError.conflict {
                // Logged as `sync.conflict` by `synchronize()`, which retries.
                throw PeriodLogRemoteError.conflict
            } catch {
                observability.logError(event: "sync.push.failed", message: error.localizedDescription)
                throw error
            }
            agreed = local
        }

        try await verify(agreed)
        return agreed
    }

    private func fetchRemote() async throws -> PeriodLogSnapshot? {
        do {
            return try await remote.fetch()
        } catch {
            observability.logError(event: "sync.fetch.failed", message: error.localizedDescription)
            throw error
        }
    }

    private func verify(_ agreed: PeriodLogSnapshot) async throws {
        let remoteAfter = try await fetchRemote()
        let localAfter = try repository.loadSnapshot()
        guard remoteAfter?.log == agreed.log, localAfter.log == agreed.log else {
            observability.logError(event: "sync.verify.failed", message: "Device and remote copies differ after the fix.")
            throw PeriodLogSyncError.verificationFailed
        }
    }
}
