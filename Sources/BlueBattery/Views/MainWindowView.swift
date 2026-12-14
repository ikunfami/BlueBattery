import AppKit
import SwiftUI

enum DeviceLayout: String {
    case list
    case cards
}

struct MainWindowView: View {
    @EnvironmentObject private var model: BatteryViewModel
    @AppStorage("mainWindowLayout") private var layout: DeviceLayout = .cards

    private var averageBattery: Int? {
        let levels = model.devices.compactMap(\.batteryLevel)
        guard !levels.isEmpty else { return nil }
        return levels.reduce(0, +) / levels.count
    }

    private var connectedCount: Int {
        model.devices.filter(\.isConnected).count
    }

    private var lowBatteryCount: Int {
        model.devices.filter { ($0.batteryLevel ?? 100) <= 20 }.count
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            if !model.devices.isEmpty && model.availability == .ready {
                overview
                Divider()
            }
            content
            Divider()
            footer
        }
        .frame(minWidth: 680, minHeight: 520)
        .onAppear {
            model.start()
            model.refresh()
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Image(nsImage: NSApplication.shared.applicationIconImage)
                .resizable()
                .frame(width: 42, height: 42)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text("BlueBattery")
                        .font(.title2.bold())
                    if model.demoModeEnabled {
                        Text("演示模式")
                            .font(.caption.bold())
                            .foregroundStyle(.red)
                    }
                }
                Text("共 \(model.devices.count) 台设备 · \(connectedCount) 台已连接")
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Picker("显示方式", selection: $layout) {
                Label("列表", systemImage: "list.bullet").tag(DeviceLayout.list)
                Label("卡片", systemImage: "square.grid.2x2").tag(DeviceLayout.cards)
            }
            .labelsHidden()
            .pickerStyle(.segmented)
            .frame(width: 170)

            Button {
                model.refresh()
            } label: {
                Label("刷新", systemImage: "arrow.clockwise")
            }
            .disabled(model.isRefreshing)
        }
        .padding(20)
    }

    private var overview: some View {
        HStack(spacing: 12) {
            SummaryCardView(
                title: "已连接",
                value: "\(connectedCount)",
                unit: "台设备",
                symbolName: "link.circle.fill",
                color: .accentColor
            )
            SummaryCardView(
                title: "平均电量",
                value: averageBattery.map { "\($0)%" } ?? "--",
                unit: "所有可读取设备",
                symbolName: "battery.75",
                color: .green
            )
            SummaryCardView(
                title: "低电量",
                value: "\(lowBatteryCount)",
                unit: "20% 及以下",
                symbolName: "exclamationmark.triangle.fill",
                color: lowBatteryCount > 0 ? .orange : .secondary
            )
        }
        .padding(16)
    }

    @ViewBuilder
    private var content: some View {
        if let message = model.availability.message {
            messageView(icon: "exclamationmark.circle", title: message)
        } else if model.devices.isEmpty {
            messageView(icon: "antenna.radiowaves.left.and.right", title: "未发现已配对的蓝牙设备")
        } else {
            ScrollView {
                if layout == .list {
                    LazyVStack(spacing: 8) {
                        ForEach(model.devices) { device in
                            DeviceRowView(device: device)
                                .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
                        }
                    }
                    .padding(16)
                } else {
                    LazyVGrid(
                        columns: [GridItem(.adaptive(minimum: 190), spacing: 12)],
                        spacing: 12
                    ) {
                        ForEach(model.devices) { device in
                            DeviceCardView(device: device)
                        }
                    }
                    .padding(16)
                }
            }
        }
    }

    private func messageView(icon: String, title: String) -> some View {
        VStack(spacing: 14) {
            Spacer()
            Image(systemName: icon)
                .font(.system(size: 42))
                .foregroundStyle(.secondary)
            Text(title)
                .font(.headline)
                .multilineTextAlignment(.center)
            Button("打开蓝牙设置", action: DeviceListView.openBluetoothSettings)
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .padding()
    }

    private var footer: some View {
        HStack {
            Toggle("自动刷新", isOn: $model.autoRefreshEnabled)
            if let lastUpdated = model.lastUpdated {
                Text("上次更新：\(lastUpdated, format: .dateTime.hour().minute().second())")
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("设置") {
                NSApplication.shared.activate(ignoringOtherApps: true)
                NSApplication.shared.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
            }
        }
        .padding(16)
    }
}

private struct SummaryCardView: View {
    let title: String
    let value: String
    let unit: String
    let symbolName: String
    let color: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbolName)
                .font(.title2)
                .foregroundStyle(color)
                .frame(width: 36, height: 36)
                .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 9))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.title3.bold())
                    .monospacedDigit()
                Text(unit)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 76)
        .background(Color.secondary.opacity(0.07), in: RoundedRectangle(cornerRadius: 11))
    }
}
