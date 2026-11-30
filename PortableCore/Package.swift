// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PortableCore",
    platforms: [.macOS(.v10_15), .iOS(.v13)],
    products: [.library(name: "PortableCore", targets: ["PortableCore"])],
    targets: [
        .target(name: "PortableCore"),
        .testTarget(name: "PortableCoreTests", dependencies: ["PortableCore"])
    ]
)
