/// Asks the system to refresh the period widget after the saved log changes. Without it the widget keeps its last
/// timeline until its next scheduled reload, so a logged period would not appear on the Home Screen.
public protocol WidgetTimelineReloading: Sendable {
    func reloadWidgets()
}

/// Does nothing. The default where no widget exists, such as the Apple Watch app, and the test double base.
public struct NoWidgetTimelineReloader: WidgetTimelineReloading {
    public init() {}

    public func reloadWidgets() {}
}

#if !os(watchOS)
import WidgetKit

/// Reloads the period widget through WidgetKit. Used by the iPhone and Mac apps that embed the widget extension.
public struct WidgetKitTimelineReloader: WidgetTimelineReloading {
    /// The kind string of the period widget (`PeriodWidget` in the widget extension).
    public static let widgetKind = "PeriodWidget"

    public init() {}

    public func reloadWidgets() {
        WidgetCenter.shared.reloadTimelines(ofKind: Self.widgetKind)
    }
}
#endif
