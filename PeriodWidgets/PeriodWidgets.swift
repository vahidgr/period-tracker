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
    @Environment(\.widgetFamily) private var family

    var body: some View {
        if let status = entry.status {
            switch family {
            case .systemMedium:
                HStack(spacing: 16) {
                    CycleRing(status: status, lineWidth: 12)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(CyclePresentation.nextPeriodText(daysUntilNextPeriod: status.daysUntilNextPeriod))
                            .font(.headline)
                        Text("Estimate")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            #if !os(macOS)
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 2) {
                    Text("Day \(status.cycleDay) · \(status.phase.title)")
                        .font(.headline)
                    ProgressView(value: CyclePresentation.cycleProgress(for: status))
                    Text(CyclePresentation.nextPeriodText(daysUntilNextPeriod: status.daysUntilNextPeriod))
                        .font(.caption2)
                }
            #endif
            default:
                CycleRing(status: status, lineWidth: 10)
            }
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
}

struct PeriodWidget: Widget {
    let kind = "PeriodWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PeriodProvider()) { entry in
            PeriodWidgetView(entry: entry)
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("Cycle")
        .description("Your cycle day, phase, and the next expected period.")
        .supportedFamilies(Self.supportedFamilies)
    }

    /// Lock Screen (accessory) families exist on iPhone and iPad only, not on Mac.
    private static var supportedFamilies: [WidgetFamily] {
        #if os(macOS)
        [.systemSmall, .systemMedium]
        #else
        [.systemSmall, .systemMedium, .accessoryRectangular]
        #endif
    }
}

@main struct PeriodWidgetsBundle: WidgetBundle {
    var body: some Widget {
        PeriodWidget()
    }
}
