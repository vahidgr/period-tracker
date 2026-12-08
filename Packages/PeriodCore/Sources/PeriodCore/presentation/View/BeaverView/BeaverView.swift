#if !os(watchOS)
import Lottie
import SwiftUI

/// The beaver mascot, playing the Lottie animation for a scene.
/// Fills the square its parent gives it. Decorative: hidden from accessibility. With Reduce Motion on, shows the first frame only.
public struct BeaverView: View {
    private let scene: BeaverScene
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(scene: BeaverScene) {
        self.scene = scene
    }

    public var body: some View {
        let animation = LottieAnimation.named(
            scene.resourceName,
            bundle: .module,
            subdirectory: "Beaver"
        )
        Group {
            if reduceMotion {
                LottieView(animation: animation)
                    .playbackMode(.paused(at: .progress(0)))
            } else {
                LottieView(animation: animation)
                    .looping()
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}
#endif
