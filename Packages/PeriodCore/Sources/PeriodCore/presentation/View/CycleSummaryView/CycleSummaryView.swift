import SwiftUI

/// The single screen shared by the iOS, macOS, and watchOS apps.
public struct CycleSummaryView: View {
    private let model: PeriodTrackerModel

    public init(model: PeriodTrackerModel) {
        self.model = model
    }

    private var accent: Color {
        guard let status = model.status else { return .secondary }
        return CyclePresentation.accent(for: status.phase).color
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                hero

                Button(model.isLoggedToday ? "Logged today" : "Period started today") {
                    model.logPeriodStartToday()
                }
                .buttonStyle(.borderedProminent)
                .tint(accent)
                .controlSize(.large)
                .disabled(model.isLoggedToday)
                .frame(maxWidth: 320)

                Button("Undo last entry") {
                    model.undoLastStart()
                }
                .buttonStyle(.bordered)
                .disabled(!model.canUndo)

                if let error = model.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }

                Text("Estimates only. Not for contraception or medical decisions.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding()
            .frame(maxWidth: 420)
            .frame(maxWidth: .infinity)
        }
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

    @ViewBuilder
    private var hero: some View {
        if let status = model.status {
            mascot(for: status)
            CycleRing(status: status)
            Text(CyclePresentation.nextPeriodText(daysUntilNextPeriod: status.daysUntilNextPeriod))
                .font(.headline)
                .multilineTextAlignment(.center)
        } else {
            mascot(for: nil)
            EmptyCycleRing()
            VStack(spacing: 6) {
                Text("No period logged yet")
                    .font(.title2.bold())
                Text("Tap below on the first day of your period.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
    }

    /// The beaver above the ring. Re-reads the clock every minute so the scene follows the time of day.
    /// Not shown on Apple Watch, where Lottie is not linked.
    @ViewBuilder
    private func mascot(for status: CycleStatus?) -> some View {
        #if !os(watchOS)
        TimelineView(.periodic(from: .now, by: 60)) { context in
            BeaverView(
                scene: BeaverScene.make(
                    for: status,
                    hour: Calendar.current.component(.hour, from: context.date)
                )
            )
        }
        #endif
    }
}
