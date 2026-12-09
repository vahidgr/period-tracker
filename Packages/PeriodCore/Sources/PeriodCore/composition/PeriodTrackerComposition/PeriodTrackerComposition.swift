import Foundation

/// Assembles the period tracker's model from its parts. Construction only; it holds no product behaviour.
public enum PeriodTrackerComposition {
    /// A model that keeps its log at `fileURL` and syncs it with `remote`.
    @MainActor
    public static func makeModel(fileURL: URL, remote: any PeriodLogRemoteStore) -> PeriodTrackerModel {
        let repository = PeriodLogRepository(fileURL: fileURL)
        return PeriodTrackerModel(
            repository: repository,
            synchronizer: PeriodLogSynchronizer(repository: repository, remote: remote)
        )
    }
}
