import CoreBluetooth
import Foundation
import IOBluetooth
import IOKit

final class BluetoothBatteryService: NSObject {
    var onDevicesChange: (([BluetoothDeviceBattery]) -> Void)?
    var onAvailabilityChange: ((BluetoothAvailability) -> Void)?
    var onRefreshComplete: (() -> Void)?

    private let batteryServiceUUID = CBUUID(string: "180F")
    private let batteryLevelUUID = CBUUID(string: "2A19")
    private let deviceInformationServiceUUID = CBUUID(string: "180A")
    private let modelNumberUUID = CBUUID(string: "2A24")
    private let firmwareRevisionUUID = CBUUID(string: "2A26")
    private let hardwareRevisionUUID = CBUUID(string: "2A27")
    private var central: CBCentralManager!
    private var devices: [String: BluetoothDeviceBattery] = [:]
    private var peripherals: [UUID: CBPeripheral] = [:]
    private var refreshGeneration = 0

    override init() {
        super.init()
        central = CBCentralManager(delegate: self, queue: .main)
    }

    func refresh() {
        guard central.state == .poweredOn else {
            onAvailabilityChange?(availability(for: central.state))
            onRefreshComplete?()
            return
        }

        onAvailabilityChange?(.ready)
        loadSystemDevices()
        refreshGeneration += 1
        let generation = refreshGeneration

        var connected: [UUID: CBPeripheral] = [:]
        for serviceUUID in [batteryServiceUUID, deviceInformationServiceUUID] {
            for peripheral in central.retrieveConnectedPeripherals(withServices: [serviceUUID]) {
                connected[peripheral.identifier] = peripheral
            }
        }

        for peripheral in connected.values {
            peripherals[peripheral.identifier] = peripheral
            peripheral.delegate = self
            switch peripheral.state {
            case .connected:
                peripheral.discoverServices([batteryServiceUUID, deviceInformationServiceUUID])
            case .disconnected:
                central.connect(peripheral)
            default:
                break
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
            guard let self, self.refreshGeneration == generation else { return }
            self.onRefreshComplete?()
        }
    }

    private func availability(for state: CBManagerState) -> BluetoothAvailability {
        switch state {
        case .poweredOn: .ready
        case .poweredOff: .poweredOff
        case .unauthorized: .unauthorized
        case .unsupported: .unsupported
        default: .unknown
        }
    }

    private func loadSystemDevices() {
        devices.removeAll()
        let paired = IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice] ?? []

        for device in paired {
            let name = device.name ?? device.nameOrAddress ?? "蓝牙设备"
            let address = device.addressString
            let id = normalized(address) ?? normalized(name) ?? UUID().uuidString
            devices[id] = BluetoothDeviceBattery(
                id: id,
                name: name,
                address: address,
                isConnected: device.isConnected(),
                batteryLevel: nil,
                kind: deviceKind(name: name, classOfDevice: UInt32(device.classOfDevice)),
                updatedAt: Date()
            )
        }

        for hidDevice in readHIDDevices() {
            merge(hidDevice)
        }
        publish()
    }

    private func merge(_ incoming: BluetoothDeviceBattery) {
        let existing = devices.values.first { device in
            if let address = normalized(incoming.address), address == normalized(device.address) {
                return true
            }
            return normalized(incoming.name) == normalized(device.name)
        }

        guard let existing else {
            devices[incoming.id] = incoming
            return
        }

        devices[existing.id] = BluetoothDeviceBattery(
            id: existing.id,
            name: existing.name,
            address: existing.address ?? incoming.address,
            isConnected: existing.isConnected || incoming.isConnected,
            batteryLevel: incoming.batteryLevel ?? existing.batteryLevel,
            kind: existing.kind == .unknown ? incoming.kind : existing.kind,
            updatedAt: incoming.updatedAt,
            modelNumber: incoming.modelNumber ?? existing.modelNumber,
            firmwareVersion: incoming.firmwareVersion ?? existing.firmwareVersion,
            hardwareVersion: incoming.hardwareVersion ?? existing.hardwareVersion
        )
    }

    private func publish() {
        let sorted = devices.values.sorted {
            if $0.isConnected != $1.isConnected {
                return $0.isConnected && !$1.isConnected
            }
            return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
        }
        onDevicesChange?(sorted)
    }

    private func normalized(_ value: String?) -> String? {
        guard let value else { return nil }
        let result = value.filter { $0.isLetter || $0.isNumber }.lowercased()
        return result.isEmpty ? nil : result
    }

    private func deviceKind(name: String, classOfDevice: UInt32? = nil) -> BluetoothDeviceBattery.Kind {
        let lowercased = name.lowercased()
        if ["airpods", "headphone", "headset", "earbuds", "耳机"].contains(where: lowercased.contains) {
            return .headphones
        }
        if ["mouse", "鼠标"].contains(where: lowercased.contains) {
            return .mouse
        }
        if ["keyboard", "键盘"].contains(where: lowercased.contains) {
            return .keyboard
        }
        if ["speaker", "音箱"].contains(where: lowercased.contains) {
            return .speaker
        }

        guard let classOfDevice else { return .unknown }
        let major = (classOfDevice >> 8) & 0x1f
        let minor = (classOfDevice >> 2) & 0x3f
        switch major {
        case 1: return .computer
        case 2: return .phone
        case 4: return .speaker
        case 5:
            switch minor & 0x30 {
            case 0x10: return .keyboard
            case 0x20: return .mouse
            default: return .unknown
            }
        default: return .unknown
        }
    }

    private func readHIDDevices() -> [BluetoothDeviceBattery] {
        var iterator = io_iterator_t()
        let result = IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOHIDDevice"), &iterator)
        guard result == KERN_SUCCESS else { return [] }
        defer { IOObjectRelease(iterator) }

        var batteries: [BluetoothDeviceBattery] = []
        while true {
            let entry = IOIteratorNext(iterator)
            if entry == 0 { break }
            defer { IOObjectRelease(entry) }

            let transport = registryString(entry, key: "Transport") ?? ""
            guard transport.localizedCaseInsensitiveContains("bluetooth") else { continue }
            guard let level = batteryLevel(entry) else { continue }

            let address = registryAddress(entry)
            let name = registryString(entry, key: "Product")
                ?? registryString(entry, key: "DeviceName")
                ?? address
                ?? "蓝牙设备"
            var registryID = UInt64(0)
            IORegistryEntryGetRegistryEntryID(entry, &registryID)

            batteries.append(BluetoothDeviceBattery(
                id: "hid-\(registryID)",
                name: name,
                address: address,
                isConnected: true,
                batteryLevel: level,
                kind: deviceKind(name: name),
                updatedAt: Date(),
                modelNumber: registryString(entry, key: "ModelNumber"),
                firmwareVersion: registryString(entry, key: "kBTFirmwareRevisionKey"),
                hardwareVersion: registryString(entry, key: "kBTHardwareRevisionKey")
            ))
        }
        return batteries
    }

    private func batteryLevel(_ entry: io_registry_entry_t) -> Int? {
        for key in ["BatteryPercent", "BatteryLevel"] {
            guard let raw = registryValue(entry, key: key), let number = raw as? NSNumber else { continue }
            let value = number.intValue
            if (0...100).contains(value) {
                return value
            }
        }
        return nil
    }

    private func registryString(_ entry: io_registry_entry_t, key: String) -> String? {
        registryValue(entry, key: key) as? String
    }

    private func registryAddress(_ entry: io_registry_entry_t) -> String? {
        for key in ["DeviceAddress", "BD_ADDR", "Address"] {
            guard let raw = registryValue(entry, key: key) else { continue }
            if let address = raw as? String {
                return address
            }
            if let data = raw as? Data {
                return data.map { String(format: "%02X", $0) }.joined(separator: ":")
            }
        }
        return nil
    }

    private func registryValue(_ entry: io_registry_entry_t, key: String) -> Any? {
        let cfKey = key as CFString
        if let value = IORegistryEntryCreateCFProperty(entry, cfKey, kCFAllocatorDefault, 0) {
            return value.takeRetainedValue()
        }
        let options = IOOptionBits(kIORegistryIterateRecursively | kIORegistryIterateParents)
        return IORegistryEntrySearchCFProperty(
            entry,
            kIOServicePlane,
            cfKey,
            kCFAllocatorDefault,
            options
        )
    }
}

extension BluetoothBatteryService: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        onAvailabilityChange?(availability(for: central.state))
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        peripheral.discoverServices([batteryServiceUUID, deviceInformationServiceUUID])
    }

    func centralManager(
        _ central: CBCentralManager,
        didFailToConnect peripheral: CBPeripheral,
        error: Error?
    ) {
        onRefreshComplete?()
    }
}

extension BluetoothBatteryService: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard error == nil else { return }
        for service in peripheral.services ?? [] {
            switch service.uuid {
            case batteryServiceUUID:
                peripheral.discoverCharacteristics([batteryLevelUUID], for: service)
            case deviceInformationServiceUUID:
                peripheral.discoverCharacteristics(
                    [modelNumberUUID, firmwareRevisionUUID, hardwareRevisionUUID],
                    for: service
                )
            default:
                break
            }
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard error == nil else { return }
        for characteristic in service.characteristics ?? [] {
            switch characteristic.uuid {
            case batteryLevelUUID, modelNumberUUID, firmwareRevisionUUID, hardwareRevisionUUID:
                peripheral.readValue(for: characteristic)
            default:
                break
            }
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard error == nil, let data = characteristic.value else { return }

        var level: Int?
        var modelNumber: String?
        var firmwareVersion: String?
        var hardwareVersion: String?

        switch characteristic.uuid {
        case batteryLevelUUID:
            guard let value = data.first, value <= 100 else { return }
            level = Int(value)
        case modelNumberUUID, firmwareRevisionUUID, hardwareRevisionUUID:
            guard let value = String(data: data, encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines),
                !value.isEmpty else { return }
            switch characteristic.uuid {
            case modelNumberUUID: modelNumber = value
            case firmwareRevisionUUID: firmwareVersion = value
            case hardwareRevisionUUID: hardwareVersion = value
            default: break
            }
        default:
            return
        }

        let name = peripheral.name ?? "蓝牙设备"
        let incoming = BluetoothDeviceBattery(
            id: "ble-\(peripheral.identifier.uuidString)",
            name: name,
            address: nil,
            isConnected: peripheral.state == .connected,
            batteryLevel: level,
            kind: deviceKind(name: name),
            updatedAt: Date(),
            modelNumber: modelNumber,
            firmwareVersion: firmwareVersion,
            hardwareVersion: hardwareVersion
        )
        merge(incoming)
        publish()
    }
}
