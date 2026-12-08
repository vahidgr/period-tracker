import PeriodCore
import SwiftUI
import WidgetKit

struct PeriodEntry: TimelineEntry {
    let date: Date
    let status: CycleStatus?
}

nonisolated struct PeriodProvider: TimelineProvider {
    private let repository = PeriodLogRepository(
        fileURL: PeriodLogRepository.defaultFileURL(appGroupID: PeriodLogRepository.appGroupID)
    )

    func placeholder(in context: Context) -> PeriodEntry {
        PeriodEntry(date: .now, status: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (PeriodEntry) -> Void) {
        completion(entry(at: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PeriodEntry>) -> Void) {
        let calendar = Calendar.current
        let now = Date()
        let nextMidnight = calendar.nextDate(
            after: now,
            matching: DateComponents(hour: 0, minute: 0),
            matchingPolicy: .nextTime
        ) ?? now.addingTimeInterval(86_400)
        completion(Timeline(entries: [entry(at: now)], policy: .after(nextMidnight)))
    }

    private func entry(at date: Date) -> PeriodEntry {
        let log = (try? repository.load()) ?? PeriodLog()
        return PeriodEntry(date: date, status: CycleCalculator.status(for: log, on: date, calendar: .current))
    }
}

struct PeriodWidgetView: View {
    let entry: PeriodEntry

    var body: some View {
        if let status = entry.status {
            VStack(alignment: .leading, spacing: 4) {
                Text("Day \(status.cycleDay)")
                    .font(.title2.bold())
                Text(status.phase.title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
                Text(daysText(status.daysUntilNextPeriod))
                    .font(.caption2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            VStack(alignment: .leading) {
                Text("No period logged")
                    .font(.headline)
                Text("Open the app to start")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func daysText(_ days: Int) -> String {
        switch days {
        case ..<0: "\(-days) days late"
        case 0: "Period expected today"
        default: "Next period in \(days) days"
        }
    }
}

struct PeriodWidget: Widget {
    let kind = "PeriodWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PeriodProvider()) { entry in
            PeriodWidgetView(entry: entry)
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("Cycle")
        .description("Your current cycle day and the next expected period.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}

@main struct PeriodWidgetsBundle: WidgetBundle {
    var body: some Widget {
        PeriodWidget()
    }
}
