import Foundation

struct BatterySample: Codable, Equatable, Identifiable {
    let date: Date
    let level: Int

    var id: Date { date }
}

@MainActor
final class BatteryHistoryService {
    private var histories: [String: [BatterySample]] = [:]
    private let minimumSampleInterval: TimeInterval = 300
    private let historyRetention: TimeInterval = 7 * 24 * 60 * 60
    private let historyFile: URL

    init() {
        let directory = FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("BlueBattery", isDirectory: true)
        historyFile = directory.appendingPathComponent("BatteryHistory.json")
        load()
    }

    func record(devices: [BluetoothDeviceBattery]) {
        let now = Date()
        var changed = false

        for device in devices {
            guard device.isConnected, let level = device.batteryLevel else { continue }
            var samples = histories[device.id] ?? []
            if let last = samples.last, now.timeIntervalSince(last.date) < minimumSampleInterval {
                continue
            }

            samples.append(BatterySample(date: now, level: level))
            samples = samples.filter { now.timeIntervalSince($0.date) <= historyRetention }
            histories[device.id] = samples
            changed = true
        }

        if changed { save() }
    }

    func samples(for deviceID: String) -> [BatterySample] {
        let cutoff = Date().addingTimeInterval(-24 * 60 * 60)
        return (histories[deviceID] ?? [])
            .filter { $0.date >= cutoff }
            .sorted { $0.date < $1.date }
    }

    static func trendDescription(for samples: [BatterySample]) -> String {
        guard samples.count >= 2, let first = samples.first, let last = samples.last else {
            return "电量数据收集中"
        }
        let hours = last.date.timeIntervalSince(first.date) / 3600
        guard hours > 0 else { return "电量数据收集中" }

        let rate = Double(last.level - first.level) / hours
        if abs(rate) < 0.1 { return "近期电量基本稳定" }
        if rate > 0 {
            return String(format: "平均每小时上升 %.1f%%", rate)
        }

        let dischargeRate = abs(rate)
        let remainingHours = Double(last.level) / dischargeRate
        let remaining: String
        if remainingHours >= 1 {
            remaining = "\(Int(remainingHours)) 小时"
        } else {
            remaining = "\(max(1, Int(remainingHours * 60))) 分钟"
        }
        return String(format: "平均每小时下降 %.1f%% · 预计剩余 %@", dischargeRate, remaining)
    }

    private func load() {
        guard let data = try? Data(contentsOf: historyFile) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        histories = (try? decoder.decode([String: [BatterySample]].self, from: data)) ?? [:]
    }

    private func save() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(histories) else { return }
        let directory = historyFile.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? data.write(to: historyFile, options: .atomic)
    }
}
