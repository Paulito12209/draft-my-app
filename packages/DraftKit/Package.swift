// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "DraftKit",
    platforms: [.macOS(.v14), .iOS(.v17)],
    products: [.library(name: "DraftKit", targets: ["DraftKit"])],
    targets: [
        .target(name: "DraftKit", resources: [.copy("Resources/Inter.ttf"), .copy("Resources/Inter-LICENSE.txt")]),
        .testTarget(name: "DraftKitTests", dependencies: ["DraftKit"]),
    ]
)
