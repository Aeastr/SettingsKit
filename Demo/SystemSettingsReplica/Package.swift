// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "SystemSettingsReplica",
    platforms: [.macOS(.v14)],
    dependencies: [.package(path: "../..")],
    targets: [
        .executableTarget(name: "SystemSettingsReplica", dependencies: ["SettingsKit"],
                          resources: [.process("Resources")]),
        .testTarget(name: "ReplicaTests", dependencies: ["SystemSettingsReplica"])
    ]
)
