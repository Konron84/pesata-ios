// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ScaleCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "ScaleCore", targets: ["ScaleCore"])],
    targets: [
        .target(name: "ScaleCore"),
        .testTarget(name: "ScaleCoreTests", dependencies: ["ScaleCore"], resources: [.process("vectors.json")]),
    ]
)
