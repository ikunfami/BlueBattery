import Foundation
import ServiceManagement
import SwiftUI

@MainActor
final class BatteryViewModel: ObservableObject {
    @Published private(set) var devices: [BluetoothDeviceBattery] = []
    @Published private(set) var availability: BluetoothAvailability = .unknown
    @Published private(set) var isRefreshing = false
    @Published private(set) var lastUpdated: Date?

    @Published var launchAtLogin: Bool {
        didSet {
            do {
                if launchAtLogin {
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
                launchAtLoginError = nil
            } catch {
                launchAtLoginError = "无法更改登录启动设置，请检查系统设置中的登录项。"
            }
            let isEnabled = SMAppService.mainApp.status == .enabled
            if launchAtLogin != isEnabled {
                launchAtLogin = isEnabled
            }
        }
    }
    @Published private(set) var launchAtLoginError: String?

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

    @Published var demoModeEnabled: Bool {
        didSet {
            UserDefaults.standard.set(demoModeEnabled, forKey: "demoModeEnabled")
            applyDemoMode()
        }
    }

    private let service = BluetoothBatteryService()
    private let notificationService = LowBatteryNotificationService()
    private let historyService = BatteryHistoryService()
    private let widgetDataService = WidgetDataService()
    private var timer: Timer?
    private var started = false
    private var customSymbols: [String: String]

    init() {
        let defaults = UserDefaults.standard
        launchAtLogin = SMAppService.mainApp.status == .enabled
        autoRefreshEnabled = defaults.object(forKey: "autoRefreshEnabled") as? Bool ?? true
        let savedInterval = defaults.object(forKey: "refreshInterval") as? Double ?? 60
        refreshInterval = [30, 60, 300].contains(savedInterval) ? savedInterval : 60
        let savedThreshold = defaults.object(forKey: "lowBatteryNotificationThreshold") as? Int ?? 10
        lowBatteryNotificationThreshold = [10, 20, 30].contains(savedThreshold) ? savedThreshold : 10
        demoModeEnabled = defaults.bool(forKey: "demoModeEnabled")
        customSymbols = defaults.dictionary(forKey: "customDeviceSymbols") as? [String: String] ?? [:]

        service.onDevicesChange = { [weak self] devices in
            Task { @MainActor in
                guard let self, !self.demoModeEnabled else { return }
                let devices = devices.map { self.applyingCustomSymbol(to: $0) }
                self.devices = devices
                self.historyService.record(devices: devices)
                self.widgetDataService.save(devices: devices)
                self.notificationService.process(
                    devices: devices,
                    threshold: self.lowBatteryNotificationThreshold
                )
            }
        }
        service.onAvailabilityChange = { [weak self] availability in
            Task { @MainActor in
                guard let self, !self.demoModeEnabled else { return }
                self.availability = availability
                if availability == .ready && self.devices.isEmpty && !self.isRefreshing {
                    self.refresh()
                }
            }
        }
        service.onRefreshComplete = { [weak self] in
            Task { @MainActor in
                guard let self, !self.demoModeEnabled else { return }
                self.isRefreshing = false
                self.lastUpdated = Date()
            }
        }
    }

    func start() {
        guard !started else { return }
        started = true
        notificationService.requestAuthorization()
        if demoModeEnabled {
            showDemoData()
        } else {
            refresh()
        }
        scheduleTimer()
    }

    func refresh() {
        guard !demoModeEnabled, !isRefreshing else { return }
        isRefreshing = true
        service.refresh()
    }

    func batteryHistory(for device: BluetoothDeviceBattery) -> [BatterySample] {
        demoModeEnabled ? Self.demoHistory(for: device.id) : historyService.samples(for: device.id)
    }

    func batteryTrend(for device: BluetoothDeviceBattery) -> String {
        BatteryHistoryService.trendDescription(for: batteryHistory(for: device))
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

    private func applyDemoMode() {
        guard started else { return }
        if demoModeEnabled {
            showDemoData()
        } else {
            devices = []
            availability = .unknown
            isRefreshing = false
            lastUpdated = nil
            notificationService.removeNotifications(for: Self.demoDevices.map(\.id))
            refresh()
        }
    }

    private func showDemoData() {
        availability = .ready
        isRefreshing = false
        devices = Self.demoDevices.map { applyingCustomSymbol(to: $0) }
        lastUpdated = Self.demoReferenceDate
        notificationService.process(devices: devices, threshold: lowBatteryNotificationThreshold)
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

    private static let demoReferenceDate = Date(timeIntervalSince1970: 1_797_248_400)

    private static let demoDevices = [
        BluetoothDeviceBattery(
            id: "demo-airpods",
            name: "AirPods Pro",
            address: nil,
            isConnected: true,
            batteryLevel: 82,
            kind: .headphones,
            updatedAt: demoReferenceDate
        ),
        BluetoothDeviceBattery(
            id: "demo-mouse",
            name: "Magic Mouse",
            address: nil,
            isConnected: true,
            batteryLevel: 18,
            kind: .mouse,
            updatedAt: demoReferenceDate
        ),
        BluetoothDeviceBattery(
            id: "demo-keyboard",
            name: "蓝牙键盘",
            address: nil,
            isConnected: false,
            batteryLevel: nil,
            kind: .keyboard,
            updatedAt: demoReferenceDate
        )
    ]

    private static func demoHistory(for deviceID: String) -> [BatterySample] {
        let levels: [Int]
        switch deviceID {
        case "demo-airpods":
            levels = [97, 94, 91, 88, 85, 83, 82]
        case "demo-mouse":
            levels = [34, 30, 28, 25, 22, 20, 18]
        default:
            return []
        }
        return levels.enumerated().map { index, level in
            BatterySample(
                date: demoReferenceDate.addingTimeInterval(Double(index - levels.count + 1) * 3600),
                level: level
            )
        }
    }
}
