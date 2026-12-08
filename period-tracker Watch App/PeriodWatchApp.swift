import PeriodCore
import SwiftUI

@main struct PeriodWatchApp: App {
    @State private var model = PeriodTrackerModel(
        repository: PeriodLogRepository(fileURL: PeriodLogRepository.defaultFileURL(appGroupID: nil))
    )

    var body: some Scene {
        WindowGroup {
            CycleSummaryView(model: model)
        }
    }
}
