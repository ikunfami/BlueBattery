import Foundation

struct BluetoothDeviceBattery: Identifiable, Equatable {
    enum Kind: Equatable {
        case headphones
        case mouse
        case keyboard
        case speaker
        case phone
        case computer
        case unknown

        var symbolName: String {
            switch self {
            case .headphones: "headphones"
            case .mouse: "computermouse"
            case .keyboard: "keyboard"
            case .speaker: "hifispeaker"
            case .phone: "iphone"
            case .computer: "laptopcomputer"
            case .unknown: "antenna.radiowaves.left.and.right"
            }
        }
    }

    let id: String
    let name: String
    let address: String?
    let isConnected: Bool
    let batteryLevel: Int?
    let kind: Kind
    let updatedAt: Date
    var customSymbolName: String? = nil

    var symbolName: String {
        customSymbolName ?? kind.symbolName
    }
}

enum BluetoothAvailability: Equatable {
    case unknown
    case ready
    case poweredOff
    case unauthorized
    case unsupported

    var message: String? {
        switch self {
        case .unknown:
            "正在检查蓝牙状态…"
        case .ready:
            nil
        case .poweredOff:
            "蓝牙已关闭，请打开蓝牙后刷新。"
        case .unauthorized:
            "请在系统设置中允许 BlueBattery 使用蓝牙。"
        case .unsupported:
            "这台 Mac 当前不支持蓝牙。"
        }
    }
}
