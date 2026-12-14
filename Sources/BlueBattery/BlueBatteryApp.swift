import AppKit
import SwiftUI

@main
struct BlueBatteryApp: App {
    @StateObject private var model = BatteryViewModel()

    init() {
        NSApplication.shared.setActivationPolicy(.accessory)
    }

    var body: some Scene {
        MenuBarExtra {
            DeviceListView()
                .environmentObject(model)
        } label: {
            Image(nsImage: MenuBarIcon.image)
                .accessibilityLabel("BlueBattery 蓝牙设备电量")
                .onAppear { model.start() }
        }
        .menuBarExtraStyle(.window)

        Window("BlueBattery", id: "main") {
            MainWindowView()
                .environmentObject(model)
        }
        .defaultSize(width: 780, height: 600)
        .windowResizability(.contentMinSize)

        Settings {
            SettingsView()
                .environmentObject(model)
        }
    }
}
