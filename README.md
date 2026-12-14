# BlueBattery

BlueBattery 是一款原生 macOS 蓝牙设备电量应用。应用常驻顶部菜单栏，点击图标即可查看设备连接状态和电量，也可以通过主窗口使用列表或卡片模式浏览设备。

## 界面预览

### 主窗口

列表模式集中展示设备连接状态和电量：

![主窗口列表模式](docs/screenshots/main-window-list.png)

卡片模式同时展示设备概览、平均电量和低电量设备数量：

![主窗口卡片模式](docs/screenshots/main-window-cards.png)

### 自定义设备图标

点击设备图标即可从耳机、鼠标、键盘、音箱、手机等图标中选择，也可以恢复自动识别的图标：

![自定义设备图标](docs/screenshots/custom-device-icon.png)

### 菜单栏

BlueBattery 常驻 macOS 顶部菜单栏：

![菜单栏中的 BlueBattery 图标](docs/screenshots/menu-bar-icon.png)

点击菜单栏图标即可查看设备电量、切换自动刷新或打开主窗口：

![菜单栏弹窗](docs/screenshots/menu-bar-popup.png)

### 设置

设置页支持开启自动刷新、选择刷新间隔、调整低电量通知阈值，以及打开系统蓝牙设置：

![BlueBattery 设置](docs/screenshots/settings.png)

## 功能

- 顶部菜单栏蓝牙电池图标和白色圆角弹窗。
- 显示已配对设备、连接状态、电池图标和电量百分比。
- 主窗口提供已连接数量、平均电量和低电量设备概览。
- 主窗口支持列表、卡片两种显示模式，并保存用户选择。
- 列表和卡片模式可查看设备名称、设备类型、真实型号，以及设备提供的固件和硬件版本。
- 支持手动刷新和每 30 秒、1 分钟或 5 分钟自动刷新。
- 设备电量低于 10%、20% 或 30% 的指定阈值时发送系统通知，默认阈值为 10%。
- 点击设备图标可修改图标，支持恢复自动识别的图标。
- 主窗口右下角可打开应用设置，设置页也可跳转到系统蓝牙设置。
- 设备图标、刷新设置和低电量通知阈值保存在本机。
- 提供蓝牙关闭、权限不足、无设备和不提供电量等状态提示。

## 运行要求

- macOS 13.0 或更高版本。
- 构建时需要 Swift 5.9 或更高版本，以及 macOS 命令行开发工具。
- 使用完整 Xcode 或 Swift Package Manager 均可继续开发。

项目只使用 AppKit、SwiftUI、CoreBluetooth、IOBluetooth、IOKit 和 UserNotifications 等系统框架，不依赖第三方软件包。

## 构建

在项目根目录执行：

```bash
./Scripts/build-app.sh
```

脚本会构建 Release 版本，生成 `BlueBattery.app`，并进行本地 ad-hoc 签名。

运行构建产物：

```bash
open BlueBattery.app
```

如果应用已经移动到“应用程序”文件夹：

```bash
open /Applications/BlueBattery.app
```

## 蓝牙权限

首次启动时，macOS 会请求蓝牙权限。需要允许 BlueBattery 使用蓝牙，应用才能读取设备信息。

如果之前拒绝了权限，可以在以下位置重新开启：

**系统设置 → 隐私与安全性 → 蓝牙 → BlueBattery**

## 低电量通知

设置页的“低电量通知”提供低于 10%、20% 和 30% 三档阈值，默认使用 10%。设备连接且电量低于所选阈值时，应用会发送 macOS 系统通知。

同一设备在一次低电量期间只通知一次；电量回升到阈值以上后，再次降低才会重新通知。修改阈值会立即按新阈值重新检查设备。

应用启动时会请求通知权限。如果之前拒绝了权限，可以在以下位置重新开启：

**系统设置 → 通知 → BlueBattery**

## 电量读取范围

应用通过以下系统接口获取设备信息：

- `IOBluetooth`：枚举已配对设备及其连接状态。
- `CoreBluetooth`：读取标准 BLE Battery Service（`180F`）中的 Battery Level 特征（`2A19`），并通过 Device Information Service（`180A`）补充型号和版本。
- `IOKit`：补充读取支持 HID 电量属性的蓝牙鼠标、键盘等设备，以及设备提供的型号、固件和硬件版本。

并非所有蓝牙设备都会向 macOS 提供电量。无法读取时，设备仍会显示在列表中，并标注“未提供电量”。

## 项目结构

```text
BlueBattery/
├── Package.swift
├── README.md
├── docs/
│   └── screenshots/
├── Resources/
│   ├── AppIcon.icns
│   ├── AppIcon.png
│   └── Info.plist
├── Scripts/
│   ├── build-app.sh
│   └── generate-app-icon.swift
└── Sources/BlueBattery/
    ├── BlueBatteryApp.swift
    ├── Models/
    │   └── BluetoothDeviceBattery.swift
    ├── Services/
    │   ├── BluetoothBatteryService.swift
    │   └── LowBatteryNotificationService.swift
    ├── ViewModels/
    │   └── BatteryViewModel.swift
    └── Views/
        ├── BatteryIndicator.swift
        ├── DeviceCardView.swift
        ├── DeviceDetailsView.swift
        ├── DeviceListView.swift
        ├── DeviceRowView.swift
        ├── EditableDeviceIcon.swift
        ├── HoverActionButton.swift
        ├── IconPickerView.swift
        ├── MainWindowView.swift
        ├── MenuBarIcon.swift
        ├── RoundedPanelBackground.swift
        └── SettingsView.swift
```
