import SwiftUI
import BlueKeeperCore

@main
struct BlueKeeperApp: App {
    @StateObject private var coordinator = AppCoordinator()

    var body: some Scene {
        MenuBarExtra {
            MenuContentView()
                .environmentObject(coordinator)
                .environmentObject(coordinator.settings)
                .environmentObject(coordinator.monitor)
                .onAppear { coordinator.startMonitoring() }
        } label: {
            Image(systemName: coordinator.iconName)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView()
                .environmentObject(coordinator)
                .environmentObject(coordinator.settings)
        }
    }
}
