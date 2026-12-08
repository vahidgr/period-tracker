import SwiftUI

@main struct MyApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                #if os(macOS)
                .frame(minWidth: 300, minHeight: 400)
                #endif
        }
        #if os(macOS)
        .defaultSize(width: 360, height: 460)
        .windowResizability(.contentMinSize)
        #endif
    }
}
