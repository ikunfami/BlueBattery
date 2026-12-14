import SwiftUI

struct DeviceCardView: View {
    let device: BluetoothDeviceBattery

    @StateObject private var detailsState = DeviceDetailsState()

    private var color: Color {
        guard let level = device.batteryLevel else { return .secondary }
        switch level {
        case ...20: return .red
        case ...50: return .orange
        default: return .green
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 12) {
                EditableDeviceIcon(device: device, size: 42)

                VStack(alignment: .leading, spacing: 4) {
                    Text(device.name)
                        .font(.headline)
                        .lineLimit(1)
                    HStack(spacing: 5) {
                        Label(device.isConnected ? "已连接" : "未连接", systemImage: "circle.fill")
                            .foregroundStyle(device.isConnected ? Color.green : Color.secondary)
                        Image(systemName: BatteryIndicator.symbolName(for: device.batteryLevel))
                            .foregroundStyle(BatteryIndicator.color(for: device.batteryLevel))
                    }
                    .font(.caption)
                }

                Spacer(minLength: 6)

                Button {
                    detailsState.isPresented = true
                } label: {
                    Image(systemName: "info.circle")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("设备详情")
                .accessibilityLabel("设备详情")
                .sheet(isPresented: $detailsState.isPresented) {
                    DeviceDetailsView(device: device)
                }
            }

            HStack(spacing: 12) {
                if let level = device.batteryLevel {
                    Text("\(level)%")
                        .font(.system(size: 26, weight: .semibold))
                        .foregroundStyle(color)
                        .monospacedDigit()
                        .frame(minWidth: 60, alignment: .leading)
                    ProgressView(value: Double(level), total: 100)
                        .tint(color)
                        .frame(maxWidth: .infinity)
                } else {
                    Text("未提供电量")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 120, alignment: .leading)
        .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.secondary.opacity(0.12))
        }
    }
}
