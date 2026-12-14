import Foundation

struct WidgetDeviceSnapshot: Codable, Equatable {
    let id: String
    let name: String
    let symbolName: String
    let isConnected: Bool
    let batteryLevel: Int?
    let updatedAt: Date
}

@MainActor
final class WidgetDataService {
    private let snapshotFile: URL

    init() {
        let directory = FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("BlueBattery", isDirectory: true)
        snapshotFile = directory.appendingPathComponent("WidgetDevices.json")
    }

    func save(devices: [BluetoothDeviceBattery]) {
        let snapshots = devices.map {
            WidgetDeviceSnapshot(
                id: $0.id,
                name: $0.name,
                symbolName: $0.symbolName,
                isConnected: $0.isConnected,
                batteryLevel: $0.batteryLevel,
                updatedAt: Date()
            )
        }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(snapshots) else { return }
        let directory = snapshotFile.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? data.write(to: snapshotFile, options: .atomic)
    }
}
