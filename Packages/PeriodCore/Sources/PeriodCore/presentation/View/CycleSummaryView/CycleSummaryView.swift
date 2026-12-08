import SwiftUI

/// The single screen shared by the iOS, macOS, and watchOS apps.
/// Nothing scrolls: the hero (beaver and ring) takes the height the text and buttons leave, and is sized to fit.
public struct CycleSummaryView: View {
    private let model: PeriodTrackerModel

    public init(model: PeriodTrackerModel) {
        self.model = model
    }

    private var accent: Color {
        guard let status = model.status else { return .secondary }
        return CyclePresentation.accent(for: status.phase).color
    }

    /// Gap between the stacked items. Smaller on Apple Watch, where the screen is small.
    private var stackSpacing: CGFloat {
        #if os(watchOS)
        8
        #else
        16
        #endif
    }

    private var contentPadding: CGFloat {
        #if os(watchOS)
        8
        #else
        16
        #endif
    }

    private var controlSize: ControlSize {
        #if os(watchOS)
        .small
        #else
        .large
        #endif
    }

    /// The beaver is drawn on iPhone, iPad, and Mac. Apple Watch has no Lottie slice, so it shows the ring alone.
    private var mascotAvailable: Bool {
        #if os(watchOS)
        false
        #else
        true
        #endif
    }

    public var body: some View {
        VStack(spacing: stackSpacing) {
            hero
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            message

            Button(model.isLoggedToday ? "Logged today" : "Period started today") {
                model.logPeriodStartToday()
            }
            .buttonStyle(.borderedProminent)
            .tint(accent)
            .controlSize(controlSize)
            .disabled(model.isLoggedToday)
            .frame(maxWidth: 320)

            Button("Undo last entry") {
                model.undoLastStart()
            }
            .buttonStyle(.bordered)
            .controlSize(controlSize)
            .disabled(!model.canUndo)

            if let error = model.errorMessage {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
            }

            Text("Estimates only. Not for contraception or medical decisions.")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(contentPadding)
        .frame(maxWidth: 420)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(alignment: .top) {
            LinearGradient(
                colors: [accent.opacity(0.12), .clear],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 420)
            .ignoresSafeArea()
        }
        .animation(.smooth, value: model.status?.cycleDay)
    }

    /// Fills the space left by the text and buttons. The layout rule picks the beaver and ring sizes from that space.
    private var hero: some View {
        GeometryReader { proxy in
            let layout = CycleLayout.make(
                in: proxy.size,
                spacing: stackSpacing,
                mascotAvailable: mascotAvailable
            )
            VStack(spacing: stackSpacing) {
                if layout.showsMascot {
                    mascot(side: layout.mascotSide)
                }
                ring
                    .frame(width: layout.ringSide, height: layout.ringSide)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
    }

    @ViewBuilder
    private var ring: some View {
        if let status = model.status {
            CycleRing(status: status)
        } else {
            EmptyCycleRing()
        }
    }

    @ViewBuilder
    private var message: some View {
        if let status = model.status {
            Text(CyclePresentation.nextPeriodText(daysUntilNextPeriod: status.daysUntilNextPeriod))
                .font(.headline)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        } else {
            VStack(spacing: 4) {
                Text("No period logged yet")
                    .font(.title3.bold())
                Text("Tap below on the first day of your period.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
        }
    }

    /// The beaver above the ring. Re-reads the clock every minute so the scene follows the time of day.
    @ViewBuilder
    private func mascot(side: CGFloat) -> some View {
        #if !os(watchOS)
        TimelineView(.periodic(from: .now, by: 60)) { context in
            BeaverView(
                scene: BeaverScene.make(
                    for: model.status,
                    hour: Calendar.current.component(.hour, from: context.date)
                )
            )
        }
        .frame(width: side, height: side)
        #endif
    }
}
