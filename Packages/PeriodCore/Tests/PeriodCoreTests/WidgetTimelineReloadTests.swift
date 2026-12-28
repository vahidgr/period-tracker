import Foundation
import Synchronization
import Testing
@testable import PeriodCore

/// Test double that counts widget reload requests.
final class RecordingWidgetReloader: WidgetTimelineReloading {
    private let count = Mutex(0)

    var reloads: Int {
        count.withLock { $0 }
    }

    func reloadWidgets() {
        count.withLock { $0 += 1 }
    }
}

@MainActor
@Suite struct WidgetTimelineReloadTests {
    let temporary = TemporaryFolders()
    let calendar = Calendar(identifier: .gregorian)

    nonisolated func day(_ d: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 1, day: d, hour: 10))!
    }

    func model(widgets: RecordingWidgetReloader, observability: RecordingObservabilityService? = nil) -> PeriodTrackerModel {
        PeriodTrackerModel(
            repository: PeriodLogRepository(fileURL: temporary.fileURL()),
            widgets: widgets,
            calendar: calendar,
            now: { self.day(5) },
            observability: observability ?? RecordingObservabilityService()
        )
    }

    @Test func loggingAPeriodStartReloadsTheWidget() {
        let widgets = RecordingWidgetReloader()
        let model = model(widgets: widgets)

        model.logPeriodStartToday()

        #expect(widgets.reloads == 1)
    }

    @Test func undoReloadsTheWidget() {
        let widgets = RecordingWidgetReloader()
        let model = model(widgets: widgets)
        model.logPeriodStartToday()

        model.undoLastStart()

        #expect(widgets.reloads == 2)
    }

    @Test func repeatingTheSameStartDoesNotReload() {
        let widgets = RecordingWidgetReloader()
        let model = model(widgets: widgets)
        model.logPeriodStartToday()

        model.logPeriodStartToday()

        #expect(widgets.reloads == 1)
    }

    @Test func failedSaveDoesNotReloadTheWidget() throws {
        let widgets = RecordingWidgetReloader()
        let observability = RecordingObservabilityService()
        // A regular file where the parent directory should be makes the save fail.
        let blocker = temporary.fileURL(named: "blocker")
        try FileManager.default.createDirectory(at: blocker.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("blocker".utf8).write(to: blocker)
        let model = PeriodTrackerModel(
            repository: PeriodLogRepository(fileURL: blocker.appendingPathComponent("period-log.json")),
            widgets: widgets,
            calendar: calendar,
            now: { self.day(5) },
            observability: observability
        )

        model.logPeriodStartToday()

        #expect(widgets.reloads == 0)
        #expect(observability.events.contains("viewModel.save.failed"))
        try? FileManager.default.removeItem(at: blocker.deletingLastPathComponent())
    }

    @Test func adoptingANewerCompanionLogReloadsTheWidget() {
        let widgets = RecordingWidgetReloader()
        let model = model(widgets: widgets)
        let companion = PeriodLogSnapshot(log: PeriodLog(starts: [day(3)]), updatedAt: day(9))

        model.receiveCompanion(companion)

        #expect(model.log == companion.log)
        #expect(widgets.reloads == 1)
    }
}
