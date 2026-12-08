import SwiftUI

public extension PhaseAccent {
    /// Fixed RGB values, so the accent looks the same in light and dark mode.
    var color: Color {
        switch self {
        case .rose: Color(red: 0.90, green: 0.36, blue: 0.48)
        case .mint: Color(red: 0.20, green: 0.66, blue: 0.54)
        case .sky: Color(red: 0.22, green: 0.54, blue: 0.92)
        case .violet: Color(red: 0.55, green: 0.42, blue: 0.86)
        }
    }
}

/// The cycle ring: progress through the estimated cycle, with the day and phase in the center.
/// Used by the main screen on every platform and by the widget.
public struct CycleRing: View {
    private let status: CycleStatus
    private let lineWidth: CGFloat

    public init(status: CycleStatus, lineWidth: CGFloat = 16) {
        self.status = status
        self.lineWidth = lineWidth
    }

    public var body: some View {
        let accent = CyclePresentation.accent(for: status.phase).color
        let progress = CyclePresentation.cycleProgress(for: status)

        ZStack {
            Circle()
                .stroke(accent.opacity(0.2), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(accent, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 2) {
                Text("Day")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text("\(status.cycleDay)")
                    .font(.system(size: 56, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                Text(status.phase.title)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.primary)
            }
        }
        .padding(lineWidth / 2)
        .frame(maxWidth: 200)
        .aspectRatio(1, contentMode: .fit)
        .animation(.smooth, value: status.cycleDay)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Day \(status.cycleDay), \(status.phase.title)")
    }
}

/// The ring's empty state: a dashed circle with a drop symbol, the same size as the ring.
public struct EmptyCycleRing: View {
    private let lineWidth: CGFloat

    public init(lineWidth: CGFloat = 16) {
        self.lineWidth = lineWidth
    }

    public var body: some View {
        ZStack {
            Circle()
                .stroke(Color.secondary.opacity(0.4), style: StrokeStyle(lineWidth: 4, dash: [8, 8]))
            Image(systemName: "drop.fill")
                .font(.system(size: 56))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
        .padding(lineWidth / 2)
        .frame(maxWidth: 200)
        .aspectRatio(1, contentMode: .fit)
    }
}
