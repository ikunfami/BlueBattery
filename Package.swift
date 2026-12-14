// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "BlueBattery",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "BlueBattery",
            path: "Sources/BlueBattery",
            linkerSettings: [
                .linkedFramework("CoreBluetooth"),
                .linkedFramework("IOBluetooth"),
                .linkedFramework("IOKit")
            ]
        ),
        .executableTarget(
            name: "BlueBatteryWidget",
            path: "Sources/BlueBatteryWidget",
            linkerSettings: [
                .linkedFramework("WidgetKit")
            ]
        )
    ]
)
