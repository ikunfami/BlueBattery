import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var model: BatteryViewModel

    var body: some View {
        Form {
            Toggle("自动刷新设备电量", isOn: $model.autoRefreshEnabled)
            Picker("刷新间隔", selection: $model.refreshInterval) {
                Text("30 秒").tag(30.0)
                Text("1 分钟").tag(60.0)
                Text("5 分钟").tag(300.0)
            }
            .disabled(!model.autoRefreshEnabled)

            Picker("低电量通知", selection: $model.lowBatteryNotificationThreshold) {
                Text("低于 10%").tag(10)
                Text("低于 20%").tag(20)
                Text("低于 30%").tag(30)
            }

            Button("打开系统蓝牙设置", action: DeviceListView.openBluetoothSettings)
        }
        .formStyle(.grouped)
        .frame(width: 360)
        .padding(12)
    }
}
