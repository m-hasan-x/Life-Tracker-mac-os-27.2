import SwiftUI

@main
struct MaksudulApp: App {
    @StateObject private var store = AppStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .frame(minWidth: 1180, minHeight: 760)
                .preferredColorScheme(.light)
        }
        .defaultSize(width: 1360, height: 860)
    }
}
