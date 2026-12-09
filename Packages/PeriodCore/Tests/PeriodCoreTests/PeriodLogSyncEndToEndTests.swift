import Foundation
import Synchronization
import Testing
@testable import PeriodCore

/// Two devices (an iPhone and a Watch) share one remote copy. Each device keeps its own file and clock.
@MainActor
@Suite struct PeriodLogSyncEndToEndTests {
    let calendar = Calendar(identifier: .gregorian)

    /// A manually advanced clock, so each device stamps its edits with the time the test chooses.
    final class TestClock: Sendable {
        private let date: Mutex<Date>

        init(_ start: Date) {
            date = Mutex(start)
        }

        var now: Date {
            date.withLock { $0 }
        }

        func set(_ newDate: Date) {
            date.withLock { $0 = newDate }
        }
    }

    final class Device {
        let model: PeriodTrackerModel
        let repository: PeriodLogRepository
        let observability: RecordingObservabilityService
        private let clock: TestClock

        @MainActor
        init(remote: InMemoryPeriodLogRemoteStore, calendar: Calendar, start: Date) {
            let fileURL = FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString)
                .appendingPathComponent("period-log.json")
            let observability = RecordingObservabilityService()
            let repository = PeriodLogRepository(fileURL: fileURL, observability: observability)
            let clock = TestClock(start)
            self.repository = repository
            self.observability = observability
            self.clock = clock
            self.model = PeriodTrackerModel(
                repository: repository,
                synchronizer: PeriodLogSynchronizer(repository: repository, remote: remote, observability: observability),
                calendar: calendar,
                now: { clock.now },
                observability: observability
            )
        }

        func advance(to date: Date) {
            clock.set(date)
        }
    }

    func day(_ d: Int, hour: Int = 10) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 1, day: d, hour: hour))!
    }

    @Test func logsUndosAndOfflineEditsConvergeAcrossPhoneAndWatch() async throws {
        let remote = InMemoryPeriodLogRemoteStore()
        let phone = Device(remote: remote, calendar: calendar, start: day(5))
        let watch = Device(remote: remote, calendar: calendar, start: day(5))

        // The phone logs a period and syncs. The watch has never synced, so it adopts the phone's log.
        phone.model.logPeriodStartToday()
        await phone.model.synchronize()
        await watch.model.synchronize()
        #expect(watch.model.log == phone.model.log)
        #expect(watch.model.log.starts == [calendar.startOfDay(for: day(5))])

        // The watch undoes the entry later. The phone must follow, not re-add the removed day.
        watch.advance(to: day(6))
        watch.model.undoLastStart()
        await watch.model.synchronize()
        await phone.model.synchronize()
        #expect(phone.model.log.starts.isEmpty)
        #expect(watch.model.log.starts.isEmpty)

        // The phone logs while the remote is unreachable. The edit stays on the phone and is pushed on the next sync.
        remote.configure { $0.fetchError = .unavailable("offline") }
        phone.advance(to: day(8))
        phone.model.logPeriodStartToday()
        await phone.model.synchronize()
        #expect(phone.model.log.starts == [calendar.startOfDay(for: day(8))])
        #expect(phone.observability.events.contains("viewModel.save.failed") == false)

        // Back online: the phone pushes its newer offline edit, then the watch adopts it.
        remote.configure { $0.fetchError = nil }
        await phone.model.synchronize()
        await watch.model.synchronize()
        #expect(watch.model.log == phone.model.log)
        #expect(remote.snapshot?.log == phone.model.log)
    }

    @Test func convergedDevicesLogNoFurtherMismatches() async throws {
        let remote = InMemoryPeriodLogRemoteStore()
        let phone = Device(remote: remote, calendar: calendar, start: day(5))
        let watch = Device(remote: remote, calendar: calendar, start: day(5))

        phone.model.logPeriodStartToday()
        await phone.model.synchronize()
        await watch.model.synchronize()

        // Once both copies agree, another sync must not log a mismatch or a failed verification.
        let mismatchesBefore = watch.observability.events.filter { $0 == "sync.mismatch" }.count
        await watch.model.synchronize()
        let mismatchesAfter = watch.observability.events.filter { $0 == "sync.mismatch" }.count
        #expect(mismatchesAfter == mismatchesBefore)
        #expect(watch.observability.events.contains("sync.verify.failed") == false)
    }
}
