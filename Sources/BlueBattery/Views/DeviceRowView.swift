import SwiftUI

struct DeviceRowView: View {
    let device: BluetoothDeviceBattery
    var compact = false

    var body: some View {
        HStack(spacing: compact ? 9 : 12) {
            EditableDeviceIcon(device: device, size: compact ? 28 : 34)

            VStack(alignment: .leading, spacing: compact ? 2 : 4) {
                Text(device.name)
                    .font(compact ? .subheadline : .headline)
                    .lineLimit(1)
                HStack(spacing: 5) {
                    Label(device.isConnected ? "已连接" : "未连接", systemImage: "circle.fill")
                        .foregroundStyle(device.isConnected ? Color.green : Color.secondary)
                        .labelStyle(.titleAndIcon)
                    if !compact {
                        Image(systemName: BatteryIndicator.symbolName(for: device.batteryLevel))
                            .foregroundStyle(BatteryIndicator.color(for: device.batteryLevel))
                    }
                }
                .font(compact ? .caption2 : .caption)
            }

            Spacer(minLength: 6)
            BatteryIndicator(
                level: device.batteryLevel,
                showsProgress: !compact,
                showsSymbol: compact
            )
        }
        .padding(.horizontal, compact ? 12 : 16)
        .padding(.vertical, compact ? 7 : 12)
    }
}
