# BlueBattery

BlueBattery 是一款原生 macOS 蓝牙设备电量应用。应用常驻顶部菜单栏，点击图标即可查看设备连接状态和电量，也可以通过主窗口使用列表或卡片模式浏览设备。

**当前版本：v1.0.2 · 作者：[@ikunfami](https://github.com/ikunfami)**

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

设置页支持登录时启动、自动刷新、刷新间隔、低电量通知阈值、演示模式，以及打开系统蓝牙设置：

![BlueBattery 设置](docs/screenshots/settings.png)

## 功能

- 顶部菜单栏蓝牙电池图标和跟随系统浅色、深色外观的圆角弹窗。
- 显示已配对设备、连接状态、电池图标和电量百分比。
- 主窗口提供已连接数量、平均电量和低电量设备概览。
- 主窗口支持列表、卡片两种显示模式，并保存用户选择。
- 列表和卡片模式可查看设备名称、设备类型、真实型号，以及设备提供的固件和硬件版本。
- 设备详情提供最近 24 小时电量曲线、每小时耗电趋势和预计剩余时间。
- 桌面小组件支持小、中两种尺寸，显示设备连接状态和电量。
- 演示模式提供固定测试设备、低电量通知和历史曲线，不写入真实数据。
- 支持登录时自动启动 BlueBattery。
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

项目只使用 AppKit、SwiftUI、Charts、WidgetKit、CoreBluetooth、IOBluetooth、IOKit、UserNotifications 和 ServiceManagement 等系统框架，不依赖第三方软件包。

## 构建

在项目根目录执行：

```bash
./Scripts/build-app.sh
```

脚本会构建 Release 版本，生成包含 WidgetKit 扩展的 `BlueBattery.app`，并对主 App 和小组件进行本地 ad-hoc 签名。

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

## 电量历史与耗电趋势

设备详情使用 macOS 原生 Charts 框架展示最近 24 小时的电量曲线。应用每台设备每 5 分钟最多记录一个采样点，历史数据保留 7 天，并以 JSON 格式保存在本机 Application Support 目录。

耗电趋势根据当前 24 小时数据的首尾采样计算，显示每小时电量变化；处于下降状态时同时给出预计剩余时间。该估算不考虑使用强度变化，仅供参考。

## 桌面小组件

小组件使用原生 WidgetKit 实现，提供小、中两种尺寸，分别最多显示 2 台和 3 台设备。设备图标、名称、连接状态和电量来自 App 在本机保存的最新快照，小组件时间线每分钟请求刷新一次。

构建后启动一次 `BlueBattery.app`，系统即可发现 `com.local.BlueBattery.widget` 扩展。在 macOS 通知中心选择“编辑小组件”，搜索 BlueBattery 并添加“BlueBattery 设备电量”。

> 已知问题：当前命令行工具链构建的 Widget Extension 在 macOS 27 上存在启动崩溃，小组件库可能暂时无法搜索到。需要继续使用完整 Xcode 工具链和有效开发签名排查。

## 演示模式

设置页开启“演示模式”后，主窗口和菜单栏的 BlueBattery 标题旁会显示红色“演示模式”标识，界面展示固定的 AirPods Pro、Magic Mouse 和蓝牙键盘测试数据，包括固定电量、低电量通知及历史曲线。演示数据不会随刷新改变，也不会写入真实电量历史或小组件快照。

关闭演示模式后，应用会移除演示通知并立即重新读取真实蓝牙设备。演示模式开关保存在本机，下次启动时沿用。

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
│   ├── Info.plist
│   ├── Widget.entitlements
│   └── WidgetInfo.plist
├── Scripts/
│   ├── build-app.sh
│   └── generate-app-icon.swift
└── Sources/
    ├── BlueBattery/
    │   ├── BlueBatteryApp.swift
    │   ├── Models/
    │   │   └── BluetoothDeviceBattery.swift
    │   ├── Services/
    │   │   ├── BatteryHistoryService.swift
    │   │   ├── BluetoothBatteryService.swift
    │   │   ├── LowBatteryNotificationService.swift
    │   │   └── WidgetDataService.swift
    │   ├── ViewModels/
    │   │   └── BatteryViewModel.swift
    │   └── Views/
    │       ├── BatteryIndicator.swift
    │       ├── DeviceCardView.swift
    │       ├── DeviceDetailsView.swift
    │       ├── DeviceListView.swift
    │       ├── DeviceRowView.swift
    │       ├── EditableDeviceIcon.swift
    │       ├── HoverActionButton.swift
    │       ├── IconPickerView.swift
    │       ├── MainWindowView.swift
    │       ├── MenuBarIcon.swift
    │       ├── RoundedPanelBackground.swift
    │       └── SettingsView.swift
    └── BlueBatteryWidget/
        └── BlueBatteryWidget.swift
```
