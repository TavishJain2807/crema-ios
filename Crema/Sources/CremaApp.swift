import SwiftUI

@main
struct CremaApp: App {
    @StateObject private var store = CremaStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .onOpenURL { url in
                    store.handleIncomingURL(url)
                }
        }
    }
}
