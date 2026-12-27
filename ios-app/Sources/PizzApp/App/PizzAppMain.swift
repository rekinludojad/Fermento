import SwiftUI

@main
struct PizzAppMain: App {
    @StateObject private var store = AppStore()
    @StateObject private var customFlours = CustomFlourStore()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ThemeProvider {
                RootTabView()
                    .environmentObject(store)
                    .environmentObject(customFlours)
            }
            .preferredColorScheme(.dark)
            .task {
                await NotificationService.shared.requestAuthorization()
                store.refreshLiveSurfaces()
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    store.reloadFromDisk()
                    store.refreshLiveSurfaces()
                }
            }
        }
    }
}
