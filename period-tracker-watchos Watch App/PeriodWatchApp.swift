import PeriodCore
import SwiftUI

/// The watch shows the same main screen as iPhone. The watch keeps its own log in its sandbox; WatchConnectivity and
/// CloudKit carry it between devices.
@main struct PeriodWatchApp: App {
    @State private var model = PeriodWatchApp.makeModel()

    var body: some Scene {
        WindowGroup {
            WatchRootView(model: model)
        }
    }

    private static func makeModel() -> PeriodTrackerModel {
        let repository = PeriodLogRepository(fileURL: PeriodLogRepository.defaultFileURL(appGroupID: nil))
        return PeriodTrackerModel(
            repository: repository,
            synchronizer: PeriodLogSynchronizer(repository: repository, remote: CloudKitPeriodLogStore())
        )
    }
}

/// Starts the companion channel and syncs on launch and whenever the watch becomes active.
private struct WatchRootView: View {
    let model: PeriodTrackerModel
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        CycleSummaryView(model: model)
            .task {
                model.startCompanionSync(WatchConnectivityPeriodLogChannel())
                await model.synchronize()
            }
            .onChange(of: scenePhase) { _, phase in
                guard phase == .active else { return }
                Task { await model.synchronize() }
            }
    }
}
