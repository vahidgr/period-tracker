import PeriodCore
import SwiftUI

/// The watch shows the same main screen as iPhone. The watch keeps its own log in its sandbox; WatchConnectivity and
/// CloudKit carry it between devices. The channel starts and the log syncs on launch and whenever the watch becomes active.
@main struct PeriodWatchApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var model = PeriodTrackerComposition.makeModel(
        fileURL: PeriodLogRepository.defaultFileURL(appGroupID: nil),
        remote: CloudKitPeriodLogStore()
    )

    var body: some Scene {
        WindowGroup {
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
}
