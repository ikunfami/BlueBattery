import Charts
import SwiftUI

final class DeviceDetailsState: ObservableObject {
    @Published var isPresented = false
}

struct DeviceDetailsView: View {
    let device: BluetoothDeviceBattery

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var model: BatteryViewModel

    var body: some View {
        let history = model.batteryHistory(for: device)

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

            VStack(alignment: .leading, spacing: 10) {
                Text("电量历史（24 小时）")
                    .font(.headline)

                if history.count >= 2 {
                    Chart(history) { sample in
                        AreaMark(
                            x: .value("时间", sample.date),
                            y: .value("电量", sample.level)
                        )
                        .foregroundStyle(
                            .linearGradient(
                                colors: [Color.accentColor.opacity(0.25), .clear],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        LineMark(
                            x: .value("时间", sample.date),
                            y: .value("电量", sample.level)
                        )
                        .foregroundStyle(Color.accentColor)
                        PointMark(
                            x: .value("时间", sample.date),
                            y: .value("电量", sample.level)
                        )
                        .foregroundStyle(Color.accentColor)
                        .symbolSize(20)
                    }
                    .chartYScale(domain: 0...100)
                    .chartYAxis {
                        AxisMarks(values: [0, 50, 100])
                    }
                    .frame(height: 150)

                    Text(model.batteryTrend(for: device))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text("暂无足够数据，电量历史会随设备刷新保存在本机。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, minHeight: 60, alignment: .center)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)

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
