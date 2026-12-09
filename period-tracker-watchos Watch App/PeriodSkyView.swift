import PeriodCore
import SwiftUI

/// The watch's only page: the period-only sky. Period days show the rain or thunderstorm scene with `Day N`.
/// Every other day, and no data, shows a plain black screen with no text and no scene.
struct PeriodSkyView: View {
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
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
    }

    /// Reads the watch's own log. A missing or unreadable file gives an empty log, so the screen never crashes.
    private static func loadLog() -> PeriodLog {
        let repository = PeriodLogRepository(fileURL: PeriodLogRepository.defaultFileURL(appGroupID: nil))
        return (try? repository.load()) ?? PeriodLog()
    }
}
