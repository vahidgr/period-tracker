import SwiftUI

/// The single screen shared by the iOS, macOS, and watchOS apps.
public struct CycleSummaryView: View {
    private let model: PeriodTrackerModel

    public init(model: PeriodTrackerModel) {
        self.model = model
    }

    public var body: some View {
        VStack(spacing: 20) {
            if let status = model.status {
                Text("Day \(status.cycleDay)")
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                Text(status.phase.title)
                    .font(.title3)
                    .foregroundStyle(.secondary)
                Text(nextPeriodText(status))
                    .font(.headline)
            } else {
                Text("No period logged yet")
                    .font(.title2.bold())
                Text("Tap below on the first day of your period.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Button(model.isLoggedToday ? "Logged today" : "Period started today") {
                model.logPeriodStartToday()
            }
            .buttonStyle(.borderedProminent)
            .disabled(model.isLoggedToday)

            Button("Undo last entry") {
                model.undoLastStart()
            }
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
    }

    private func nextPeriodText(_ status: CycleStatus) -> String {
        switch status.daysUntilNextPeriod {
        case ..<0: "Period \(-status.daysUntilNextPeriod) days late"
        case 0: "Period expected today"
        case 1: "Next period in 1 day"
        default: "Next period in \(status.daysUntilNextPeriod) days"
        }
    }
}
