import Foundation
import Observation

/// Holds the single-screen state and handles the two user actions.
@MainActor
@Observable
public final class PeriodTrackerModel {
    public private(set) var log: PeriodLog
    public private(set) var errorMessage: String?
    /// True when the saved file could not be read at launch. Writes are paused until the user starts over.
    public private(set) var isLoadFailed = false

    private let repository: PeriodLogRepository
    private let synchronizer: PeriodLogSynchronizer?
    private let companionSynchronizer: PeriodLogCompanionSynchronizer
    private let now: @Sendable () -> Date
    private let calendar: Calendar
    private let observability: any ObservabilityService
    private let widgets: any WidgetTimelineReloading
    /// The last queued sync. Each new sync waits for it, so syncs run one at a time in the order requested.
    private var syncQueue: Task<Void, Never>?
    private var companion: (any PeriodLogCompanionChannel)?

    public init(
        repository: PeriodLogRepository,
        synchronizer: PeriodLogSynchronizer? = nil,
        widgets: any WidgetTimelineReloading = NoWidgetTimelineReloader(),
        calendar: Calendar = .current,
        now: @escaping @Sendable () -> Date = { Date() },
        observability: any ObservabilityService = OSLogObservabilityService(category: "viewModel")
    ) {
        self.repository = repository
        self.synchronizer = synchronizer
        self.widgets = widgets
        self.companionSynchronizer = PeriodLogCompanionSynchronizer(repository: repository, observability: observability)
        self.calendar = calendar
        self.now = now
        self.observability = observability
        do {
            self.log = try repository.load()
        } catch {
            observability.logError(event: "viewModel.load.failed", message: error.localizedDescription)
            self.log = PeriodLog()
            self.errorMessage = "Could not read saved data."
            self.isLoadFailed = true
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

    /// False while the saved file is unreadable. Logging and undo are disabled then.
    public var canLog: Bool {
        !isLoadFailed
    }

    public func logPeriodStartToday() {
        guard ensureWritesAllowed() else { return }
        guard log.logStart(on: now(), calendar: calendar) else { return }
        persist()
    }

    public func undoLastStart() {
        guard ensureWritesAllowed() else { return }
        guard log.removeLatestStart() != nil else { return }
        persist()
    }

    /// Moves the unreadable file aside (kept, never deleted), then starts with an empty log and syncs. Does nothing
    /// when the load did not fail. If the move fails, the block stays and the failure is logged.
    public func startOverAfterLoadFailure() {
        guard isLoadFailed else { return }
        do {
            _ = try repository.moveUnreadableFileAside(now: now(), calendar: calendar)
        } catch {
            observability.logError(event: "viewModel.startOver.failed", message: error.localizedDescription)
            return
        }
        isLoadFailed = false
        errorMessage = nil
        log = PeriodLog()
        if synchronizer != nil {
            Task { await synchronize() }
        }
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

    /// Connects the paired companion device. Snapshots it sends are applied as they arrive. Calling this again
    /// has no effect.
    public func startCompanionSync(_ channel: any PeriodLogCompanionChannel) {
        guard companion == nil else { return }
        companion = channel
        channel.activate()
        Task { @MainActor in
            for await snapshot in channel.received {
                self.receiveCompanion(snapshot)
            }
        }
    }

    /// Applies a snapshot from the companion. If the device copy is newer, sends it back once so the companion
    /// converges. An adopted snapshot is then reconciled with iCloud at once, so iCloud decides the shared copy and
    /// the pair does not keep a copy iCloud has not agreed to. Only adoption triggers this, so two agreeing devices
    /// never send each other snapshots in a loop. Failures are logged and leave the device log unchanged.
    func receiveCompanion(_ snapshot: PeriodLogSnapshot) {
        do {
            switch try companionSynchronizer.receive(snapshot) {
            case .inSync:
                break
            case let .adopted(agreed):
                log = agreed.log
                widgets.reloadWidgets()
                if synchronizer != nil {
                    Task { await synchronize() }
                }
            case let .keptLocal(local):
                sendCompanion(local)
            }
        } catch {
            // Already logged by the companion synchronizer.
        }
    }

    private func runSynchronization(_ synchronizer: PeriodLogSynchronizer) async {
        do {
            let agreed = try await synchronizer.synchronize()
            if agreed.log != log {
                log = agreed.log
                widgets.reloadWidgets()
            }
            sendCompanion(agreed)
        } catch {
            // Already logged by the synchronizer; the device keeps its own copy until the next attempt.
        }
    }

    private func sendCompanion(_ snapshot: PeriodLogSnapshot) {
        // The channel logs its own send failures; a failed send does not stop CloudKit sync.
        try? companion?.send(snapshot)
    }

    /// Saves the current log as changed now, then sends it to the companion and syncs. Returns `false` when the save
    /// failed; the failure is logged.
    @discardableResult
    private func persist() -> Bool {
        // Defence in depth: the public actions check first, before they change the in-memory log.
        guard ensureWritesAllowed() else { return false }
        let snapshot = PeriodLogSnapshot(log: log, updatedAt: now())
        do {
            try repository.save(snapshot)
            errorMessage = nil
        } catch {
            observability.logError(event: "viewModel.save.failed", message: error.localizedDescription)
            errorMessage = "Could not save. Try again."
            return false
        }
        widgets.reloadWidgets()
        sendCompanion(snapshot)
        if synchronizer != nil {
            Task { await synchronize() }
        }
        return true
    }

    /// Returns `false` and logs `viewModel.write.blocked` while the saved file is unreadable.
    private func ensureWritesAllowed() -> Bool {
        guard !isLoadFailed else {
            observability.logError(event: "viewModel.write.blocked", message: "Saved data could not be read; writes are paused.")
            return false
        }
        return true
    }

    #if DEBUG
    /// DEBUG only: makes the saved log match a cycle pick from the dev toolbar. `.live` restores the log from before
    /// the first non-Live pick. Other picks write through `persist()`, the same path as a logged start, so they sync.
    func applyDevCycle(_ cycle: DevSceneOverride.Cycle) {
        guard ensureWritesAllowed() else { return }
        guard let target = DevCycleFixture.log(for: cycle, now: now(), calendar: calendar) else {
            restoreDevLog()
            return
        }
        guard prepareDevBackup() else { return }
        log = target
        persist()
    }

    /// DEBUG only: restores the log saved before the first dev cycle pick, then deletes that backup. Does nothing
    /// when there is no backup. A failed restore is logged and the backup is kept for the next attempt.
    func restoreDevLog() {
        guard ensureWritesAllowed() else { return }
        let backup = devBackup
        guard backup.exists else { return }
        do {
            log = try backup.load()
        } catch {
            observability.logError(event: "devCycle.restore.failed", message: error.localizedDescription)
            return
        }
        guard persist() else { return }
        do {
            try backup.delete()
        } catch {
            observability.logError(event: "devCycle.backup.delete.failed", message: error.localizedDescription)
        }
    }

    /// Keeps the log from before the first dev pick. Returns `false` when it cannot be read, so the saved log is not
    /// overwritten without a backup.
    private func prepareDevBackup() -> Bool {
        let backup = devBackup
        guard !backup.exists else { return true }
        do {
            try backup.save(try repository.loadSnapshot().log)
            return true
        } catch {
            observability.logError(event: "devCycle.backup.failed", message: error.localizedDescription)
            errorMessage = "Could not save. Try again."
            return false
        }
    }

    private var devBackup: DevLogBackupStore {
        DevLogBackupStore(repositoryURL: repository.fileURL)
    }
    #endif
}
