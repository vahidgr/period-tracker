import Foundation
import Testing
@testable import PeriodCore

@Suite struct PeriodLogSyncPlannerTests {
    let planner = PeriodLogSyncPlanner()
    let earlier = Date(timeIntervalSince1970: 1_000)
    let later = Date(timeIntervalSince1970: 2_000)
    let start = Date(timeIntervalSince1970: 500)
    let other = Date(timeIntervalSince1970: 700)

    @Test func noRemoteAndNoLocalDataIsInSync() {
        #expect(planner.plan(local: .empty, remote: nil) == .inSync)
    }

    @Test func noRemoteWithLocalDataPushesLocal() {
        let local = PeriodLogSnapshot(log: PeriodLog(starts: [start]), updatedAt: earlier)
        #expect(planner.plan(local: local, remote: nil) == .useLocal(.remoteMissing))
    }

    @Test func identicalLogsAreInSyncWhateverTheTimestamps() {
        let local = PeriodLogSnapshot(log: PeriodLog(starts: [start]), updatedAt: earlier)
        let remote = PeriodLogSnapshot(log: PeriodLog(starts: [start]), updatedAt: later)
        #expect(planner.plan(local: local, remote: remote) == .inSync)
    }

    @Test func newerRemoteWins() {
        let local = PeriodLogSnapshot(log: PeriodLog(starts: [start]), updatedAt: earlier)
        let remote = PeriodLogSnapshot(log: PeriodLog(starts: [start, other]), updatedAt: later)
        #expect(planner.plan(local: local, remote: remote) == .useRemote(.localOlder, remote))
    }

    @Test func newerLocalWins() {
        let local = PeriodLogSnapshot(log: PeriodLog(), updatedAt: later)
        let remote = PeriodLogSnapshot(log: PeriodLog(starts: [start]), updatedAt: earlier)
        #expect(planner.plan(local: local, remote: remote) == .useLocal(.remoteOlder))
    }

    @Test func sameTimeDifferentLogsLetsRemoteWin() {
        let local = PeriodLogSnapshot(log: PeriodLog(starts: [start]), updatedAt: earlier)
        let remote = PeriodLogSnapshot(log: PeriodLog(starts: [other]), updatedAt: earlier)
        #expect(planner.plan(local: local, remote: remote) == .useRemote(.sameTimeDifferentLog, remote))
    }
}
