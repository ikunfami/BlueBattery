import Foundation
import UserNotifications

final class LowBatteryNotificationService: NSObject {
    private let center = UNUserNotificationCenter.current()
    private var notifiedDevices: Set<String> = []
    private var activeThreshold = 10

    override init() {
        super.init()
        center.delegate = self
    }

    func requestAuthorization() {
        center.requestAuthorization(options: [.alert]) { _, _ in }
    }

    func process(devices: [BluetoothDeviceBattery], threshold: Int) {
        if threshold != activeThreshold {
            activeThreshold = threshold
            notifiedDevices.removeAll()
        }

        let currentDeviceIDs = Set(devices.map(\.id))
        notifiedDevices.formIntersection(currentDeviceIDs)

        for device in devices {
            guard device.isConnected, let level = device.batteryLevel else {
                notifiedDevices.remove(device.id)
                continue
            }

            guard level < threshold else {
                notifiedDevices.remove(device.id)
                continue
            }

            guard !notifiedDevices.contains(device.id) else { continue }
            notifiedDevices.insert(device.id)
            sendNotification(for: device, level: level, threshold: threshold)
        }
    }

    func removeNotifications(for deviceIDs: [String]) {
        let identifiers = deviceIDs.map { "low-battery-\($0)" }
        center.removeDeliveredNotifications(withIdentifiers: identifiers)
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
        notifiedDevices.subtract(deviceIDs)
    }

    private func sendNotification(for device: BluetoothDeviceBattery, level: Int, threshold: Int) {
        let content = UNMutableNotificationContent()
        content.title = "\(device.name) 电量低"
        content.body = "当前电量 \(level)%，低于 \(threshold)% 的通知阈值。"

        let request = UNNotificationRequest(
            identifier: "low-battery-\(device.id)",
            content: content,
            trigger: nil
        )
        center.add(request)
    }
}

extension LowBatteryNotificationService: UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner]
    }
}
