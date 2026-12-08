import PeriodCore
import SwiftUI

struct ContentView: View {
    @State private var model = PeriodTrackerModel(
        repository: PeriodLogRepository(
            fileURL: PeriodLogRepository.defaultFileURL(appGroupID: PeriodLogRepository.appGroupID)
        )
    )

    var body: some View {
        CycleSummaryView(model: model)
    }
}

#Preview {
    ContentView()
}
