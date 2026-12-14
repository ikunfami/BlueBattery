import SwiftUI
import WidgetKit

struct WidgetDeviceSnapshot: Codable, Equatable, Identifiable {
    let id: String
    let name: String
    let symbolName: String
    let isConnected: Bool
    let batteryLevel: Int?
    let updatedAt: Date
}

struct BlueBatteryWidgetEntry: TimelineEntry {
    let date: Date
    let devices: [WidgetDeviceSnapshot]
}

struct BlueBatteryWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> BlueBatteryWidgetEntry {
        BlueBatteryWidgetEntry(date: Date(), devices: Self.sampleDevices)
    }

    func getSnapshot(
        in context: Context,
        completion: @escaping (BlueBatteryWidgetEntry) -> Void
    ) {
        completion(BlueBatteryWidgetEntry(date: Date(), devices: loadDevices()))
    }

    func getTimeline(
        in context: Context,
        completion: @escaping (Timeline<BlueBatteryWidgetEntry>) -> Void
    ) {
        let entry = BlueBatteryWidgetEntry(date: Date(), devices: loadDevices())
        let refreshDate = Date().addingTimeInterval(60)
        completion(Timeline(entries: [entry], policy: .after(refreshDate)))
    }

    private func loadDevices() -> [WidgetDeviceSnapshot] {
        let file = FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("BlueBattery/WidgetDevices.json")
        guard let data = try? Data(contentsOf: file) else { return [] }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return (try? decoder.decode([WidgetDeviceSnapshot].self, from: data)) ?? []
    }

    private static let sampleDevices = [
        WidgetDeviceSnapshot(
            id: "sample-headphones",
            name: "AirPods Pro",
            symbolName: "headphones",
            isConnected: true,
            batteryLevel: 82,
            updatedAt: Date()
        ),
        WidgetDeviceSnapshot(
            id: "sample-mouse",
            name: "Magic Mouse",
            symbolName: "computermouse",
            isConnected: true,
            batteryLevel: 18,
            updatedAt: Date()
        )
    ]
}

struct BlueBatteryWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: BlueBatteryWidgetEntry

    private var deviceLimit: Int {
        family == .systemSmall ? 2 : 3
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "battery.75")
                Text("BlueBattery")
                    .font(.headline)
                Spacer()
            }

            if entry.devices.isEmpty {
                Text("打开 BlueBattery 后显示设备电量")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            } else {
                ForEach(entry.devices.prefix(deviceLimit)) { device in
                    HStack(spacing: 8) {
                        Image(systemName: device.symbolName)
                            .frame(width: 20)
                            .foregroundStyle(Color.accentColor)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(device.name)
                                .font(.caption)
                                .lineLimit(1)
                            Text(device.isConnected ? "已连接" : "未连接")
                                .font(.caption2)
                                .foregroundStyle(device.isConnected ? .green : .secondary)
                        }
                        Spacer(minLength: 4)
                        if let level = device.batteryLevel {
                            Text("\(level)%")
                                .font(.caption.bold())
                                .foregroundStyle(level < 20 ? .red : .primary)
                                .monospacedDigit()
                        } else {
                            Text("--")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding()
    }
}

struct BlueBatteryDeviceWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "com.local.BlueBattery.widget", provider: BlueBatteryWidgetProvider()) {
            BlueBatteryWidgetEntryView(entry: $0)
        }
        .configurationDisplayName("BlueBattery 设备电量")
        .description("查看蓝牙设备连接状态和电量。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct BlueBatteryWidgets: WidgetBundle {
    var body: some Widget {
        BlueBatteryDeviceWidget()
    }
}
