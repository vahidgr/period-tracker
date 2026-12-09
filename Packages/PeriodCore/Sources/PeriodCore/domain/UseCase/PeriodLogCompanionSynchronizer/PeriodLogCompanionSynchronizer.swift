import Foundation

/// Applies a snapshot received from the companion device with the same rule as CloudKit sync. Every mismatch is
/// logged before it is fixed, and an adopted snapshot is read back and checked.
public struct PeriodLogCompanionSynchronizer: Sendable {
    private let repository: PeriodLogRepository
    private let planner: PeriodLogSyncPlanner
    private let observability: any ObservabilityService

    public init(
        repository: PeriodLogRepository,
        planner: PeriodLogSyncPlanner = PeriodLogSyncPlanner(),
        observability: any ObservabilityService = OSLogObservabilityService(category: "sync")
    ) {
        self.repository = repository
        self.planner = planner
        self.observability = observability
    }

    public func receive(_ companion: PeriodLogSnapshot) throws -> PeriodLogCompanionOutcome {
        let local = try repository.loadSnapshot()
        switch planner.plan(local: local, remote: companion) {
        case .inSync:
            return .inSync(local)
        case let .useRemote(mismatch, snapshot):
            observability.logError(
                event: "sync.mismatch",
                message: "Device copy fixed from companion: \(mismatch.rawValue)."
            )
            do {
                try repository.save(snapshot)
            } catch {
                observability.logError(event: "sync.save.failed", message: error.localizedDescription)
                throw error
            }
            guard try repository.loadSnapshot().log == snapshot.log else {
                observability.logError(event: "sync.verify.failed", message: "Companion copy did not persist.")
                throw PeriodLogSyncError.verificationFailed
            }
            return .adopted(snapshot)
        case let .useLocal(mismatch):
            observability.logError(
                event: "sync.mismatch",
                message: "Companion copy is older; device copy kept: \(mismatch.rawValue)."
            )
            return .keptLocal(local)
        }
    }
}
