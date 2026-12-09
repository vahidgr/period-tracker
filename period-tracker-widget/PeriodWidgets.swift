import PeriodCore
import SwiftUI
import WidgetKit

struct PeriodEntry: TimelineEntry {
    let date: Date
    /// Sky and day text for a period day; `nil` on any other day or with no data (the widget shows nothing).
    let content: PeriodSkyContent?
}

nonisolated struct PeriodProvider: TimelineProvider {
    private let repository = PeriodLogRepository(
        fileURL: PeriodLogRepository.defaultFileURL(appGroupID: PeriodLogRepository.appGroupID)
    )

    func placeholder(in context: Context) -> PeriodEntry {
        PeriodEntry(date: .now, content: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (PeriodEntry) -> Void) {
        let log = loadLog()
        completion(entry(at: .now, log: log, calendar: .current))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PeriodEntry>) -> Void) {
        let calendar = Calendar.current
        let now = Date()
        let log = loadLog()
        // Entries at 00:00, 06:00, and 18:00 over the next 24 hours, so the day and night scene changes on time.
        let entries = entryDates(from: now, calendar: calendar).map { entry(at: $0, log: log, calendar: calendar) }
        let nextMidnight = calendar.nextDate(
            after: now,
            matching: DateComponents(hour: 0, minute: 0, second: 0),
            matchingPolicy: .nextTime
        ) ?? now.addingTimeInterval(86_400)
        completion(Timeline(entries: entries, policy: .after(nextMidnight)))
    }

    /// The current time followed by each 00:00, 06:00, and 18:00 boundary within the next 24 hours.
    private func entryDates(from now: Date, calendar: Calendar) -> [Date] {
        let end = now.addingTimeInterval(86_400)
        let boundaries = [0, 6, 18].compactMap { hour in
            calendar.nextDate(
                after: now,
                matching: DateComponents(hour: hour, minute: 0, second: 0),
                matchingPolicy: .nextTime
            )
        }
        return [now] + boundaries.filter { $0 <= end }.sorted()
    }

    private func loadLog() -> PeriodLog {
        (try? repository.load()) ?? PeriodLog()
    }

    private func entry(at date: Date, log: PeriodLog, calendar: Calendar) -> PeriodEntry {
        let status = CycleCalculator.status(for: log, on: date, calendar: calendar)
        let hour = calendar.component(.hour, from: date)
        return PeriodEntry(date: date, content: PeriodSkyRule.content(for: status, hour: hour))
    }
}

struct PeriodWidgetView: View {
    let entry: PeriodEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        content
            .containerBackground(for: .widget) {
                if let sky = entry.content, showsScene {
                    PeriodWeatherSky(condition: sky.condition, isNight: sky.isNight, frozenAt: entry.date)
                        .accessibilityHidden(true)
                } else {
                    Color.clear
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        if let sky = entry.content {
            switch family {
            #if !os(macOS)
            case .accessoryRectangular:
                // Lock Screen accessories are tinted by the system, so no scene: the text only.
                Text(sky.title)
                    .font(.headline)
            #endif
            default:
                VStack(alignment: .leading) {
                    Text(sky.title)
                        .font(.headline)
                        .foregroundStyle(.white)
                    Spacer(minLength: 0)
                }
                .padding()
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        } else {
            // Blank state: no scene and no text.
            Color.clear
        }
    }

    /// Scene families fill the widget with the sky; accessory families show text only.
    private var showsScene: Bool {
        #if os(macOS)
        true
        #else
        family != .accessoryRectangular
        #endif
    }
}

struct PeriodWidget: Widget {
    let kind = "PeriodWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PeriodProvider()) { entry in
            PeriodWidgetView(entry: entry)
        }
        .configurationDisplayName("Period Sky")
        .description("Shows the sky and the day number on period days only. Blank on other days.")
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
