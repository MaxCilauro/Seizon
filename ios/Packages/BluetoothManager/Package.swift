// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "BluetoothManager",
    platforms: [
        .iOS("27.0"),
    ],
    products: [
        .library(
            name: "BluetoothManager",
            targets: ["BluetoothManager"]
        ),
    ],
    targets: [
        .target(
            name: "BluetoothManager"
        ),
        .testTarget(
            name: "BluetoothManagerTests",
            dependencies: ["BluetoothManager"]
        ),
    ]
)
