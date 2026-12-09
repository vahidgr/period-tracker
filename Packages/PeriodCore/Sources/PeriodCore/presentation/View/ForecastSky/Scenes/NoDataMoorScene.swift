import SwiftUI

/// The noData scene: an overcast moor (ui-spec v2.2, math-A.md). Live mode runs a 30 fps TimelineView for drift,
/// breathing fog, the tarn ripple and star twinkle, and pauses while the scene is inactive. Reduce Motion, Always-On
/// (luminance reduced) and any frozen use draw the frozen frame: no timeline and no task.
struct NoDataMoorScene: View {
    let isNight: Bool
    /// Non-nil selects the frozen frame. Its value is not read: the frame is always the t = 0 state.
    var frozenAt: Date?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced

    init(isNight: Bool, frozenAt: Date? = nil) {
        self.isNight = isNight
        self.frozenAt = frozenAt
    }

    var body: some View {
        Group {
            if frozenAt != nil || reduceMotion || isLuminanceReduced {
                Canvas { context, size in
                    NoDataMoorPainter.draw(&context, size: size, isNight: isNight, time: nil)
                }
            } else {
                TimelineView(.animation(minimumInterval: 1.0 / 30, paused: scenePhase != .active)) { timeline in
                    Canvas { context, size in
                        NoDataMoorPainter.draw(
                            &context,
                            size: size,
                            isNight: isNight,
                            time: timeline.date.timeIntervalSinceReferenceDate
                        )
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
