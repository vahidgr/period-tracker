import PeriodCore
import SwiftUI
import WidgetKit

struct PeriodEntry: TimelineEntry {
    let date: Date
    /// Sky and day text for a period day; `nil` on any other day or with no data (the widget shows nothing).
    let content: PeriodSkyContent?
    /// One frame of the animated sky loop. `nil` for a static entry: no scene, a snapshot, or a frame that could not be
    /// computed, which then shows the frozen frame at `date`.
    let frame: PeriodSkyFrame?
}

nonisolated struct PeriodProvider: TimelineProvider {
    private let repository = PeriodLogRepository(
        fileURL: PeriodLogRepository.defaultFileURL(appGroupID: PeriodLogRepository.appGroupID)
    )

    func placeholder(in context: Context) -> PeriodEntry {
        PeriodEntry(date: .now, content: nil, frame: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (PeriodEntry) -> Void) {
        let log = loadLog()
        completion(entry(at: .now, log: log, calendar: .current))
    }

    /// A period day gets one loop of frames from now until the loop ends (see `PeriodSkyMotion.loopEnd`), and the widget
    /// reloads when it ends. Any other day gets one blank entry, reloaded at midnight when the phase can change.
    func getTimeline(in context: Context, completion: @escaping (Timeline<PeriodEntry>) -> Void) {
        let calendar = Calendar.current
        let now = Date()
        let log = loadLog()
        let current = entry(at: now, log: log, calendar: calendar)
        guard let sky = current.content else {
            completion(Timeline(entries: [current], policy: .after(nextMidnight(after: now, calendar: calendar))))
            return
        }
        let loopEnd = PeriodSkyMotion.loopEnd(from: now, calendar: calendar)
        let frames = showsScene(in: context.family)
            ? PeriodSkyMotion.frames(
                condition: sky.condition,
                start: now,
                size: context.displaySize,
                isDesktop: Self.isDesktop,
                frameRate: PeriodSkyMotion.frameRate,
                duration: loopEnd.timeIntervalSince(now)
            )
            : []
        let entries = frames.isEmpty
            ? [current]
            : frames.map { PeriodEntry(date: $0.date, content: sky, frame: $0) }
        completion(Timeline(entries: entries, policy: .after(loopEnd)))
    }

    private static var isDesktop: Bool {
        #if os(macOS)
        true
        #else
        false
        #endif
    }

    private func nextMidnight(after now: Date, calendar: Calendar) -> Date {
        calendar.nextDate(
            after: now,
            matching: DateComponents(hour: 0, minute: 0, second: 0),
            matchingPolicy: .nextTime
        ) ?? now.addingTimeInterval(86_400)
    }

    /// A failed read is logged through OSLog and the widget shows its blank state.
    private func loadLog() -> PeriodLog {
        PeriodLogReadOnlyLoader.load(from: repository, observability: OSLogObservabilityService(category: "widget"))
    }

    private func entry(at date: Date, log: PeriodLog, calendar: Calendar) -> PeriodEntry {
        let status = CycleCalculator.status(for: log, on: date, calendar: calendar)
        let hour = calendar.component(.hour, from: date)
        return PeriodEntry(date: date, content: PeriodSkyRule.content(for: status, hour: hour), frame: nil)
    }
}

/// Scene families fill the widget with the sky; accessory families show text only.
private func showsScene(in family: WidgetFamily) -> Bool {
    #if os(macOS)
    true
    #else
    family != .accessoryRectangular
    #endif
}

struct PeriodWidgetView: View {
    let entry: PeriodEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        content
            .containerBackground(for: .widget) {
                if let sky = entry.content, showsScene(in: family) {
                    if let frame = entry.frame {
                        PeriodWeatherSky(condition: sky.condition, isNight: sky.isNight, frame: frame)
                            .accessibilityHidden(true)
                    } else {
                        PeriodWeatherSky(condition: sky.condition, isNight: sky.isNight, frozenAt: entry.date)
                            .accessibilityHidden(true)
                    }
                } else if entry.content == nil {
                    // Blank day or no data: the standard system background, not a clear fill. A clear fill shows
                    // WidgetKit's default white tile on the Home Screen.
                    Rectangle().fill(.background)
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
                VStack {
                    PeriodSkyTitle(content: sky)
                    Spacer(minLength: 0)
                }
                .padding()
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
        } else {
            // Blank state: no scene and no text.
            Color.clear
        }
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
