import SwiftUI

@main
struct PizzAppMain: App {
    @StateObject private var store = AppStore()

    var body: some Scene {
        WindowGroup {
            ThemeProvider {
                RootTabView()
                    .environmentObject(store)
            }
            .task {
                await NotificationService.shared.requestAuthorization()
                store.refreshLiveSurfaces()
            }
        }
    }
}
