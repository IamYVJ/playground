import SwiftUI

@main
struct PlaygroundApp: App {
    @StateObject private var store = ProjectStore()

    var body: some Scene {
        WindowGroup {
            CatalogView()
                .environmentObject(store)
        }
    }
}
