// swift-tools-version:6.0
// PothosKit – platform-independent core of PÓTHOS.
// Contains domain models, business logic, persistence orchestration,
// backup/migration and planning engines. Depends only on Foundation and
// Observation so it compiles and is tested on macOS, iOS and Linux.
import PackageDescription

let package = Package(
    name: "PothosKit",
    defaultLocalization: "de",
    platforms: [
        .iOS(.v18),
        .macOS(.v14)
    ],
    products: [
        .library(name: "PothosKit", targets: ["PothosKit"])
    ],
    targets: [
        .target(
            name: "PothosKit",
            path: "Sources/PothosKit"
        ),
        .testTarget(
            name: "PothosKitTests",
            dependencies: ["PothosKit"],
            path: "Tests/PothosKitTests"
        )
    ],
    swiftLanguageModes: [.v5]
)
