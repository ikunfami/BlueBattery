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

        let connected = central.retrieveConnectedPeripherals(withServices: [batteryServiceUUID])
        for peripheral in connected {
            peripherals[peripheral.identifier] = peripheral
            peripheral.delegate = self
            switch peripheral.state {
            case .connected:
                peripheral.discoverServices([batteryServiceUUID])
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
            updatedAt: incoming.updatedAt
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
                updatedAt: Date()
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
        peripheral.discoverServices([batteryServiceUUID])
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
        guard error == nil, let service = peripheral.services?.first(where: { $0.uuid == batteryServiceUUID }) else {
            return
        }
        peripheral.discoverCharacteristics([batteryLevelUUID], for: service)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard error == nil,
              let characteristic = service.characteristics?.first(where: { $0.uuid == batteryLevelUUID }) else {
            return
        }
        peripheral.readValue(for: characteristic)
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard error == nil,
              characteristic.uuid == batteryLevelUUID,
              let data = characteristic.value,
              let level = data.first,
              level <= 100 else {
            return
        }

        let name = peripheral.name ?? "蓝牙设备"
        let incoming = BluetoothDeviceBattery(
            id: "ble-\(peripheral.identifier.uuidString)",
            name: name,
            address: nil,
            isConnected: peripheral.state == .connected,
            batteryLevel: Int(level),
            kind: deviceKind(name: name),
            updatedAt: Date()
        )
        merge(incoming)
        publish()
    }
}
