import Foundation

/// Assembles the period tracker's model from its parts. Construction only; it holds no product behaviour.
public enum PeriodTrackerComposition {
    /// A model that keeps its log at `fileURL`, syncs it with `remote`, and refreshes widgets through `widgets`.
    @MainActor
    public static func makeModel(
        fileURL: URL,
        remote: any PeriodLogRemoteStore,
        widgets: any WidgetTimelineReloading = NoWidgetTimelineReloader()
    ) -> PeriodTrackerModel {
        let repository = PeriodLogRepository(fileURL: fileURL)
        return PeriodTrackerModel(
            repository: repository,
            synchronizer: PeriodLogSynchronizer(repository: repository, remote: remote),
            widgets: widgets
        )
    }
}
