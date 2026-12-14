import SwiftUI

struct DeviceIconOption: Identifiable {
    let symbolName: String
    let title: String

    var id: String { symbolName }

    static let options = [
        DeviceIconOption(symbolName: "headphones", title: "耳机"),
        DeviceIconOption(symbolName: "computermouse", title: "鼠标"),
        DeviceIconOption(symbolName: "keyboard", title: "键盘"),
        DeviceIconOption(symbolName: "hifispeaker", title: "音箱"),
        DeviceIconOption(symbolName: "iphone", title: "手机"),
        DeviceIconOption(symbolName: "laptopcomputer", title: "电脑"),
        DeviceIconOption(symbolName: "applewatch", title: "手表"),
        DeviceIconOption(symbolName: "gamecontroller", title: "游戏手柄"),
        DeviceIconOption(symbolName: "printer", title: "打印机"),
        DeviceIconOption(symbolName: "tv", title: "电视"),
        DeviceIconOption(symbolName: "camera", title: "相机"),
        DeviceIconOption(symbolName: "antenna.radiowaves.left.and.right", title: "蓝牙设备")
    ]
}

struct IconPickerView: View {
    let device: BluetoothDeviceBattery

    @EnvironmentObject private var model: BatteryViewModel
    @Environment(\.dismiss) private var dismiss

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 4)

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 3) {
                Text("选择设备图标")
                    .font(.headline)
                Text(device.name)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(DeviceIconOption.options) { option in
                    Button {
                        model.setCustomSymbol(option.symbolName, for: device)
                        dismiss()
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: option.symbolName)
                                .font(.title2)
                                .frame(height: 28)
                            Text(option.title)
                                .font(.caption)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .frame(maxWidth: .infinity, minHeight: 64)
                        .background(
                            device.symbolName == option.symbolName ? Color.accentColor.opacity(0.16) : Color.clear,
                            in: RoundedRectangle(cornerRadius: 9)
                        )
                        .overlay {
                            if device.symbolName == option.symbolName {
                                RoundedRectangle(cornerRadius: 9)
                                    .stroke(Color.accentColor, lineWidth: 1.5)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }

            Button("恢复自动图标") {
                model.setCustomSymbol(nil, for: device)
                dismiss()
            }
            .disabled(device.customSymbolName == nil)
        }
        .padding(16)
        .frame(width: 340)
    }
}
