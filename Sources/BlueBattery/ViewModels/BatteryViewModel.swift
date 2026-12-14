import Foundation
import SwiftUI

@MainActor
final class BatteryViewModel: ObservableObject {
    @Published private(set) var devices: [BluetoothDeviceBattery] = []
    @Published private(set) var availability: BluetoothAvailability = .unknown
    @Published private(set) var isRefreshing = false
    @Published private(set) var lastUpdated: Date?

    @Published var autoRefreshEnabled: Bool {
        didSet {
            UserDefaults.standard.set(autoRefreshEnabled, forKey: "autoRefreshEnabled")
            scheduleTimer()
        }
    }

    @Published var refreshInterval: Double {
        didSet {
            UserDefaults.standard.set(refreshInterval, forKey: "refreshInterval")
            scheduleTimer()
        }
    }

    @Published var lowBatteryNotificationThreshold: Int {
        didSet {
            UserDefaults.standard.set(lowBatteryNotificationThreshold, forKey: "lowBatteryNotificationThreshold")
            notificationService.process(devices: devices, threshold: lowBatteryNotificationThreshold)
        }
    }

    private let service = BluetoothBatteryService()
    private let notificationService = LowBatteryNotificationService()
    private var timer: Timer?
    private var started = false
    private var customSymbols: [String: String]
    private let isDemo = ProcessInfo.processInfo.environment["BLUEBATTERY_DEMO"] == "1"

    init() {
        let defaults = UserDefaults.standard
        autoRefreshEnabled = defaults.object(forKey: "autoRefreshEnabled") as? Bool ?? true
        let savedInterval = defaults.object(forKey: "refreshInterval") as? Double ?? 60
        refreshInterval = [30, 60, 300].contains(savedInterval) ? savedInterval : 60
        let savedThreshold = defaults.object(forKey: "lowBatteryNotificationThreshold") as? Int ?? 10
        lowBatteryNotificationThreshold = [10, 20, 30].contains(savedThreshold) ? savedThreshold : 10
        customSymbols = defaults.dictionary(forKey: "customDeviceSymbols") as? [String: String] ?? [:]

        service.onDevicesChange = { [weak self] devices in
            Task { @MainActor in
                guard let self else { return }
                let devices = devices.map { self.applyingCustomSymbol(to: $0) }
                self.devices = devices
                self.notificationService.process(
                    devices: devices,
                    threshold: self.lowBatteryNotificationThreshold
                )
            }
        }
        service.onAvailabilityChange = { [weak self] availability in
            Task { @MainActor in
                guard let self else { return }
                self.availability = availability
                if availability == .ready && self.devices.isEmpty && !self.isRefreshing {
                    self.refresh()
                }
            }
        }
        service.onRefreshComplete = { [weak self] in
            Task { @MainActor in
                self?.isRefreshing = false
                self?.lastUpdated = Date()
            }
        }
    }

    func start() {
        guard !started else { return }
        started = true
        notificationService.requestAuthorization()
        if isDemo {
            availability = .ready
            devices = Self.demoDevices.map { applyingCustomSymbol(to: $0) }
            notificationService.process(devices: devices, threshold: lowBatteryNotificationThreshold)
            lastUpdated = Date()
        } else {
            refresh()
        }
        scheduleTimer()
    }

    func refresh() {
        guard !isRefreshing else { return }
        if isDemo {
            lastUpdated = Date()
            return
        }
        isRefreshing = true
        service.refresh()
    }

    func setCustomSymbol(_ symbolName: String?, for device: BluetoothDeviceBattery) {
        if let symbolName {
            customSymbols[device.id] = symbolName
        } else {
            customSymbols.removeValue(forKey: device.id)
        }
        UserDefaults.standard.set(customSymbols, forKey: "customDeviceSymbols")
        devices = devices.map { $0.id == device.id ? applyingCustomSymbol(to: $0) : $0 }
    }

    private func applyingCustomSymbol(to device: BluetoothDeviceBattery) -> BluetoothDeviceBattery {
        var device = device
        device.customSymbolName = customSymbols[device.id]
        return device
    }

    private func scheduleTimer() {
        timer?.invalidate()
        guard autoRefreshEnabled else { return }
        let timer = Timer(timeInterval: refreshInterval, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private static let demoDevices = [
        BluetoothDeviceBattery(
            id: "demo-airpods",
            name: "AirPods Pro",
            address: nil,
            isConnected: true,
            batteryLevel: 82,
            kind: .headphones,
            updatedAt: Date()
        ),
        BluetoothDeviceBattery(
            id: "demo-mouse",
            name: "Magic Mouse",
            address: nil,
            isConnected: true,
            batteryLevel: 18,
            kind: .mouse,
            updatedAt: Date()
        ),
        BluetoothDeviceBattery(
            id: "demo-keyboard",
            name: "蓝牙键盘",
            address: nil,
            isConnected: false,
            batteryLevel: nil,
            kind: .keyboard,
            updatedAt: Date()
        )
    ]
}
