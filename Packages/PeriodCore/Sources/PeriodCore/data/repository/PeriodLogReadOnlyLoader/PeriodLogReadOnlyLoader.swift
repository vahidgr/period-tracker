/// Loads the saved log for a read-only consumer such as the widget. A failed read is logged and the caller gets an
/// empty log, so the widget shows its blank state instead of failing silently.
public enum PeriodLogReadOnlyLoader {
    public static func load(
        from repository: PeriodLogRepository,
        observability: any ObservabilityService
    ) -> PeriodLog {
        do {
            return try repository.load()
        } catch {
            observability.logError(event: "widget.load.failed", message: error.localizedDescription)
            return PeriodLog()
        }
    }
}
