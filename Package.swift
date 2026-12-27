// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "amazon-event-stream",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Amazon Event Stream", targets: ["Amazon Event Stream"])
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/amazon-publications", branch: "main"),
        .package(url: "https://github.com/rule-codes/binary", branch: "main"),
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(url: "https://github.com/rule-codes/crc", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-6838", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-9562", branch: "main"),
    ],
    targets: [
        .target(
            name: "Amazon Event Stream",
            dependencies: [
                .product(name: "Amazon", package: "amazon-publications"),
                .product(name: "Binary", package: "binary"),
                .product(name: "Byte", package: "byte"),
                .product(name: "CRC", package: "crc"),
                .product(name: "IETF RFC 6838", package: "ietf-rfc-6838"),
                .product(name: "IETF RFC 9562", package: "ietf-rfc-9562"),
            ]
        ),
        .testTarget(
            name: "Amazon Event Stream Tests",
            dependencies: [
                .target(name: "Amazon Event Stream"),
                .product(name: "Byte", package: "byte"),
                .product(name: "CRC", package: "crc"),
                .product(name: "IETF RFC 6838", package: "ietf-rfc-6838"),
                .product(name: "IETF RFC 9562", package: "ietf-rfc-9562"),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
