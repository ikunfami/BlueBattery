import SwiftUI

struct DeviceCardView: View {
    let device: BluetoothDeviceBattery

    private var color: Color {
        guard let level = device.batteryLevel else { return .secondary }
        switch level {
        case ...20: return .red
        case ...50: return .orange
        default: return .green
        }
    }

    private var batterySymbol: String {
        guard let level = device.batteryLevel else { return "battery.0" }
        switch level {
        case ...25: return "battery.25"
        case ...50: return "battery.50"
        case ...75: return "battery.75"
        default: return "battery.100"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                EditableDeviceIcon(device: device, size: 42)
                Spacer()
                Image(systemName: batterySymbol)
                    .font(.title2)
                    .foregroundStyle(color)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(device.name)
                    .font(.headline)
                    .lineLimit(1)
                Text(device.isConnected ? "已连接" : "未连接")
                    .font(.caption)
                    .foregroundStyle(device.isConnected ? Color.green : Color.secondary)
            }

            HStack(alignment: .firstTextBaseline) {
                if let level = device.batteryLevel {
                    Text("\(level)%")
                        .font(.system(size: 26, weight: .semibold))
                        .foregroundStyle(color)
                        .monospacedDigit()
                } else {
                    Text("未提供电量")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }

            if let level = device.batteryLevel {
                ProgressView(value: Double(level), total: 100)
                    .tint(color)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 158, alignment: .leading)
        .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.secondary.opacity(0.12))
        }
    }
}
