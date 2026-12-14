import SwiftUI

final class DeviceIconPickerState: ObservableObject {
    @Published var isPresented = false
}

struct EditableDeviceIcon: View {
    let device: BluetoothDeviceBattery
    let size: CGFloat

    @StateObject private var pickerState = DeviceIconPickerState()

    var body: some View {
        Button {
            pickerState.isPresented = true
        } label: {
            Image(systemName: device.symbolName)
                .font(.system(size: size * 0.48))
                .foregroundStyle(device.isConnected ? Color.accentColor : Color.secondary)
                .frame(width: size, height: size)
                .background(Color.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: size * 0.24))
        }
        .buttonStyle(.plain)
        .help("编辑设备图标")
        .popover(isPresented: $pickerState.isPresented, arrowEdge: .bottom) {
            IconPickerView(device: device)
        }
    }
}
