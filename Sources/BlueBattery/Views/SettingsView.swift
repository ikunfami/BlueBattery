import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var model: BatteryViewModel

    var body: some View {
        VStack(spacing: 0) {
            Form {
            Toggle("登录时启动 BlueBattery", isOn: $model.launchAtLogin)
            if let launchAtLoginError = model.launchAtLoginError {
                Text(launchAtLoginError)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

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

            Toggle("演示模式", isOn: $model.demoModeEnabled)
            Text("使用固定测试数据，不影响真实设备、电量历史和小组件。")
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack {
                Spacer()
                Button("打开系统蓝牙设置", action: DeviceListView.openBluetoothSettings)
            }
            }
            .formStyle(.grouped)

            VStack(spacing: 4) {
                SettingsLink(
                    title: versionDescription,
                    url: URL(string: "https://github.com/ikunfami/BlueBattery")!
                )
                SettingsLink(
                    title: "作者 @ikunfami",
                    url: URL(string: "https://github.com/ikunfami")!
                )
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
        }
        .frame(width: 360)
        .padding(12)
    }

    private var versionDescription: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "--"
        return "版本 v\(version)"
    }
}

private struct SettingsLink: View {
    let title: String
    let url: URL

    @StateObject private var hoverState = HoverActionState()
    @Environment(\.openURL) private var openURL

    var body: some View {
        Button {
            openURL(url)
        } label: {
            Text(title)
                .foregroundStyle(hoverState.isHovered ? Color.blue : Color.secondary)
        }
        .buttonStyle(.plain)
        .onHover { hoverState.isHovered = $0 }
        .animation(.easeOut(duration: 0.12), value: hoverState.isHovered)
    }
}
