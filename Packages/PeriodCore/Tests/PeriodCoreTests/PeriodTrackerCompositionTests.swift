import Foundation
import Testing
@testable import PeriodCore

/// The composition root the Watch app uses: a model whose log syncs with the remote copy.
@MainActor
@Suite struct PeriodTrackerCompositionTests {
    func temporaryFileURL() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathComponent("period-log.json")
    }

    @Test func synchronizeCopiesTheDeviceLogToTheRemote() async {
        let remote = InMemoryPeriodLogRemoteStore()
        let model = PeriodTrackerComposition.makeModel(fileURL: temporaryFileURL(), remote: remote)
        model.logPeriodStartToday()
        await model.synchronize()
        #expect(model.log.starts.count == 1)
        #expect(remote.snapshot?.log == model.log)
    }

    @Test func synchronizeAdoptsTheRemoteLogWhenTheDeviceHasNone() async throws {
        let remoteLog = PeriodLog(starts: [Date(timeIntervalSince1970: 1_767_225_600)])
        let remote = InMemoryPeriodLogRemoteStore(
            snapshot: PeriodLogSnapshot(log: remoteLog, updatedAt: Date(timeIntervalSince1970: 1_767_225_600))
        )
        let model = PeriodTrackerComposition.makeModel(fileURL: temporaryFileURL(), remote: remote)
        await model.synchronize()
        #expect(model.log == remoteLog)
    }
}
