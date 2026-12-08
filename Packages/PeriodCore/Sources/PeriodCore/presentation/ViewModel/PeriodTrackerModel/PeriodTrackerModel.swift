import Foundation
import Observation

/// Holds the single-screen state and handles the two user actions.
@MainActor
@Observable
public final class PeriodTrackerModel {
    public private(set) var log: PeriodLog
    public private(set) var errorMessage: String?

    private let repository: PeriodLogRepository
    private let now: @Sendable () -> Date
    private let calendar: Calendar
    private let observability: any ObservabilityService

    public init(
        repository: PeriodLogRepository,
        calendar: Calendar = .current,
        now: @escaping @Sendable () -> Date = { Date() },
        observability: any ObservabilityService = OSLogObservabilityService(category: "viewModel")
    ) {
        self.repository = repository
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

    private func persist() {
        do {
            try repository.save(log)
            errorMessage = nil
        } catch {
            observability.logError(event: "viewModel.save.failed", message: error.localizedDescription)
            errorMessage = "Could not save. Try again."
        }
    }
}
