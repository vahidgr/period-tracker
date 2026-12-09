import PeriodCore
import SwiftUI

/// The watch's only page: the period-only sky. Period days show the rain or thunderstorm scene with `Day N`.
/// Every other day, and no data, shows a plain black screen with no text and no scene.
struct PeriodSkyView: View {
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    @Environment(\.scenePhase) private var scenePhase
    @State private var log = PeriodSkyView.loadLog()

    var body: some View {
        TimelineView(.everyMinute) { context in
            let date = context.date
            let status = CycleCalculator.status(for: log, on: date, calendar: .current)
            let content = PeriodSkyRule.content(
                for: status,
                hour: Calendar.current.component(.hour, from: date)
            )

            ZStack {
                Color.black
                    .ignoresSafeArea()

                if let content {
                    PeriodWeatherSky(
                        condition: content.condition,
                        isNight: content.isNight,
                        frozenAt: isLuminanceReduced ? Date() : nil
                    )
                    .ignoresSafeArea()

                    Text(content.title)
                        .font(.system(.largeTitle, design: .rounded, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .frame(maxWidth: 148)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                        .padding(.top, 36)
                        .accessibilityLabel(content.title)
                }
            }
        }
        .task { await syncAndReload() }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await syncAndReload() }
        }
    }

    /// Syncs the watch's log with the shared CloudKit copy, then shows the result. Failures are logged by the
    /// synchronizer; the watch keeps the log it already has.
    private func syncAndReload() async {
        let synchronizer = PeriodLogSynchronizer(repository: Self.repository(), remote: CloudKitPeriodLogStore())
        _ = try? await synchronizer.synchronize()
        log = Self.loadLog()
    }

    /// The watch keeps its own file in its sandbox; CloudKit carries the log between devices.
    private static func repository() -> PeriodLogRepository {
        PeriodLogRepository(fileURL: PeriodLogRepository.defaultFileURL(appGroupID: nil))
    }

    /// Reads the watch's own log. A missing or unreadable file gives an empty log, so the screen never crashes.
    private static func loadLog() -> PeriodLog {
        (try? repository().load()) ?? PeriodLog()
    }
}
