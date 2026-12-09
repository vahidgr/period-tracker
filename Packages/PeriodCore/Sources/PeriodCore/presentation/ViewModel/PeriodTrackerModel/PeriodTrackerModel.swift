import Foundation
import Observation

/// Holds the single-screen state and handles the two user actions.
@MainActor
@Observable
public final class PeriodTrackerModel {
    public private(set) var log: PeriodLog
    public private(set) var errorMessage: String?

    private let repository: PeriodLogRepository
    private let synchronizer: PeriodLogSynchronizer?
    private let now: @Sendable () -> Date
    private let calendar: Calendar
    private let observability: any ObservabilityService
    /// The last queued sync. Each new sync waits for it, so syncs run one at a time in the order requested.
    private var syncQueue: Task<Void, Never>?

    public init(
        repository: PeriodLogRepository,
        synchronizer: PeriodLogSynchronizer? = nil,
        calendar: Calendar = .current,
        now: @escaping @Sendable () -> Date = { Date() },
        observability: any ObservabilityService = OSLogObservabilityService(category: "viewModel")
    ) {
        self.repository = repository
        self.synchronizer = synchronizer
        self.calendar = calendar
        self.now = now
        self.observability = observability
        do {
            self.log = try repository.load()
        } catch {
            observability.logError(event: "viewModel.load.failed", message: error.localizedDescription)
            self.log = PeriodLog()
            self.errorMessage = "Could not read saved data."
        }
    }

    public var status: CycleStatus? {
        CycleCalculator.status(for: log, on: now(), calendar: calendar)
    }

    public var isLoggedToday: Bool {
        guard let latest = log.starts.last else { return false }
        return calendar.isDate(latest, inSameDayAs: now())
    }

    public var canUndo: Bool {
        !log.starts.isEmpty
    }

    public func logPeriodStartToday() {
        guard log.logStart(on: now(), calendar: calendar) else { return }
        persist()
    }

    public func undoLastStart() {
        guard log.removeLatestStart() != nil else { return }
        persist()
    }

    /// Reconciles the device log with the shared copy. Called on launch, whenever the app becomes active, and after
    /// each local change. Failures are logged by the synchronizer and leave the device log unchanged.
    public func synchronize() async {
        guard let synchronizer else { return }
        let previous = syncQueue
        let task = Task { @MainActor in
            await previous?.value
            await self.runSynchronization(synchronizer)
        }
        syncQueue = task
        await task.value
    }

    private func runSynchronization(_ synchronizer: PeriodLogSynchronizer) async {
        do {
            log = try await synchronizer.synchronize().log
        } catch {
            // Already logged by the synchronizer; the device keeps its own copy until the next attempt.
        }
    }

    private func persist() {
        do {
            try repository.save(PeriodLogSnapshot(log: log, updatedAt: now()))
            errorMessage = nil
        } catch {
            observability.logError(event: "viewModel.save.failed", message: error.localizedDescription)
            errorMessage = "Could not save. Try again."
            return
        }
        if synchronizer != nil {
            Task { await synchronize() }
        }
    }
}
