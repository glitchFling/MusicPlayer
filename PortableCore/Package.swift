// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PortableCore",
    products: [.library(name: "PortableCore", targets: ["PortableCore"])],
    targets: [
        .target(name: "PortableCore"),
        .testTarget(name: "PortableCoreTests", dependencies: ["PortableCore"])
    ]
)
