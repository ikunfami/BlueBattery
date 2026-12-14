import AppKit
import SwiftUI

struct DeviceListView: View {
    @EnvironmentObject private var model: BatteryViewModel
    @Environment(\.openWindow) private var openWindow

    private var deviceListHeight: CGFloat {
        let count = CGFloat(model.devices.count)
        return min(max(count * 48 - 6, 42), 240)
    }

    private var summary: String {
        guard !model.devices.isEmpty else { return "蓝牙设备电量" }
        let connected = model.devices.filter(\.isConnected).count
        return "\(model.devices.count) 台设备 · \(connected) 台已连接"
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            content
            footer
        }
        .frame(width: 320)
        .background(RoundedPanelBackground())
        .onAppear { model.start() }
    }

    private var header: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Text("BlueBattery")
                        .font(.system(size: 15, weight: .semibold))
                    if model.demoModeEnabled {
                        Text("演示模式")
                            .font(.caption2.bold())
                            .foregroundStyle(.red)
                    }
                }
                Text(summary)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Spacer()
            if model.isRefreshing {
                ProgressView()
                    .controlSize(.mini)
            }
            Button {
                model.refresh()
            } label: {
                Image(systemName: "arrow.clockwise")
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .disabled(model.isRefreshing)
            .help("立即刷新")

            Button {
                NSApplication.shared.activate(ignoringOtherApps: true)
                NSApplication.shared.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
            } label: {
                Image(systemName: "gearshape")
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .help("设置")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    @ViewBuilder
    private var content: some View {
        if let message = model.availability.message {
            statusView(message)
        } else if model.devices.isEmpty {
            emptyView
        } else {
            ScrollView {
                LazyVStack(spacing: 6) {
                    ForEach(model.devices) { device in
                        DeviceRowView(device: device, compact: true)
                    }
                }
            }
            .frame(height: deviceListHeight)
            .padding(.horizontal, 8)
        }
    }

    private var emptyView: some View {
        VStack(spacing: 8) {
            Image(systemName: "antenna.radiowaves.left.and.right")
                .font(.system(size: 26))
                .foregroundStyle(.secondary)
            Text("未发现已配对的蓝牙设备")
                .font(.subheadline)
            Text("请先在系统设置中连接设备")
                .font(.caption)
                .foregroundStyle(.secondary)
            Button("打开蓝牙设置", action: Self.openBluetoothSettings)
                .controlSize(.small)
        }
        .frame(maxWidth: .infinity, minHeight: 150)
    }

    private func statusView(_ message: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: "exclamationmark.circle")
                .font(.system(size: 26))
                .foregroundStyle(.secondary)
            Text(message)
                .font(.caption)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Button("打开蓝牙设置", action: Self.openBluetoothSettings)
                .controlSize(.small)
        }
        .frame(maxWidth: .infinity, minHeight: 150)
        .padding(.horizontal, 18)
    }

    private var footer: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Label("自动刷新", systemImage: "arrow.clockwise.circle")
                    .font(.caption)
                Spacer()
                if let lastUpdated = model.lastUpdated {
                    Text(lastUpdated, format: .dateTime.hour().minute().second())
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Toggle("自动刷新", isOn: $model.autoRefreshEnabled)
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .controlSize(.mini)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .padding(.top, 2)

            HStack {
                HoverActionButton(title: "打开主窗口", systemImage: "macwindow") {
                    openWindow(id: "main")
                    NSApplication.shared.activate(ignoringOtherApps: true)
                }

                Spacer()

                HoverActionButton(title: "退出", systemImage: "power") {
                    NSApplication.shared.terminate(nil)
                }
            }
            .font(.caption)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
        }
    }

    static func openBluetoothSettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.Bluetooth-Settings.extension")!
        NSWorkspace.shared.open(url)
    }
}
