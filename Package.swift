// swift-tools-version:5.5
import PackageDescription

let package = Package(
    name: "calendars",
    platforms: [
        .macOS(.v10_15)
    ],
    products: [
        .executable(name: "calendars-cli", targets: ["calendars"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser", .upToNextMinor(from: "1.3.1")),
    ],
    targets: [
        .executableTarget(
            name: "calendars",
            dependencies: ["CalendarsLibrary"],
            exclude: ["Info.plist"],
            linkerSettings: [
                .unsafeFlags([
                    "-Xlinker", "-sectcreate",
                    "-Xlinker", "__TEXT",
                    "-Xlinker", "__info_plist",
                    "-Xlinker", "Sources/calendars/Info.plist",
                ])
            ]
        ),
        .target(
            name: "CalendarsLibrary",
            dependencies: [
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
            ]
        ),
        .testTarget(
            name: "CalendarsTests",
            dependencies: ["CalendarsLibrary"]
        ),
    ]
)
