import SwiftUI

/// The `Day N` line over the period-only sky on Apple Watch and in the widgets. One style for every target, so the
/// text matches wherever the sky appears. Each target sets the frame and safe-area padding around it.
public struct PeriodSkyTitle: View {
    let content: PeriodSkyContent

    public init(content: PeriodSkyContent) {
        self.content = content
    }

    public var body: some View {
        Text(content.title)
            .font(.system(.largeTitle, design: .rounded, weight: .bold))
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .accessibilityLabel(content.title)
    }
}
