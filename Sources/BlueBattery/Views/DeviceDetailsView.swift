import SwiftUI

final class DeviceDetailsState: ObservableObject {
    @Published var isPresented = false
}

struct DeviceDetailsView: View {
    let device: BluetoothDeviceBattery

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 0) {
                LabeledContent("名称", value: device.name)
                    .padding(12)
                Divider()
                    .padding(.leading, 12)
                LabeledContent("设备类型", value: device.typeName)
                    .padding(12)
                Divider()
                    .padding(.leading, 12)
                LabeledContent("型号名称", value: device.modelNumber ?? "未提供型号")
                    .padding(12)
                if let firmwareVersion = device.firmwareVersion {
                    Divider()
                        .padding(.leading, 12)
                    LabeledContent("固件版本", value: firmwareVersion)
                        .padding(12)
                }
                if let hardwareVersion = device.hardwareVersion {
                    Divider()
                        .padding(.leading, 12)
                    LabeledContent("硬件版本", value: hardwareVersion)
                        .padding(12)
                }
            }
            .textSelection(.enabled)
            .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
            .padding(20)

            Divider()

            HStack {
                Spacer()
                Button("关闭") {
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
            }
            .padding(12)
        }
        .frame(width: 480)
    }
}
