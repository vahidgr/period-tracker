import PeriodCore
import SwiftUI

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var model = ContentView.makeModel()

    var body: some View {
        CycleSummaryView(model: model)
            .task {
                #if os(iOS)
                model.startCompanionSync(WatchConnectivityPeriodLogChannel())
                #endif
                await model.synchronize()
            }
            .onChange(of: scenePhase) { _, phase in
                guard phase == .active else { return }
                Task { await model.synchronize() }
            }
    }

    /// The iPhone keeps the shared App Group file (read by the widget) and syncs it through CloudKit.
    private static func makeModel() -> PeriodTrackerModel {
        let repository = PeriodLogRepository(
            fileURL: PeriodLogRepository.defaultFileURL(appGroupID: PeriodLogRepository.appGroupID)
        )
        return PeriodTrackerModel(
            repository: repository,
            synchronizer: PeriodLogSynchronizer(repository: repository, remote: CloudKitPeriodLogStore()),
            widgets: WidgetKitTimelineReloader()
        )
    }
}

#Preview {
    ContentView()
}
