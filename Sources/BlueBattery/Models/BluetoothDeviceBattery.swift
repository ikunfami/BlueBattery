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

    var typeName: String {
        switch symbolName {
        case "headphones": "耳机"
        case "computermouse": "鼠标"
        case "keyboard": "键盘"
        case "hifispeaker": "音箱"
        case "iphone": "手机"
        case "laptopcomputer": "电脑"
        case "applewatch": "手表"
        case "gamecontroller": "游戏手柄"
        case "printer": "打印机"
        case "tv": "电视"
        case "camera": "相机"
        default: "蓝牙设备"
        }
    }

    var modelNumber: String? = nil
    var firmwareVersion: String? = nil
    var hardwareVersion: String? = nil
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
