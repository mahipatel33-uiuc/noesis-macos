// swift-tools-version: 5.9
import PackageDescription
let package = Package(name: "Noesis", platforms: [.macOS(.v14)], targets: [
    .executableTarget(name: "Noesis", resources: [.copy("shore.png")]),
    .testTarget(name: "NoesisTests", dependencies: ["Noesis"], resources: [.copy("Fixtures")])
])
