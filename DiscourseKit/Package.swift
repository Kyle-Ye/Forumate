// swift-tools-version: 6.4
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "DiscourseKit",
    platforms: [.iOS(.v27), .macOS(.v27), .tvOS(.v27), .watchOS(.v27), .visionOS(.v27)],
    products: [
        .library(name: "DiscourseKit", targets: ["DiscourseKit"]),
        .library(name: "DiscourseModel", targets: ["DiscourseModel"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-http-types.git", from: "1.9.0"),
        .package(url: "https://github.com/WeTransfer/Mocker.git", from: "2.3.0"),
    ],
    targets: [
        .target(name: "DiscourseModel"),
        .target(
            name: "DiscourseClient",
            dependencies: [
                "DiscourseModel",
                .product(name: "HTTPTypes", package: "swift-http-types"),
                .product(name: "HTTPTypesFoundation", package: "swift-http-types"),
            ]
        ),
        .target(
            name: "DiscourseKit",
            dependencies: [
                "DiscourseClient",
                "DiscourseModel",
            ]
        ),
        .testTarget(
            name: "DiscourseClientTests",
            dependencies: [
                "DiscourseClient",
                .product(name: "Mocker", package: "Mocker"),
            ],
            resources: [.copy("Fixtures")]
        ),
        .testTarget(
            name: "DiscourseModelTests",
            dependencies: ["DiscourseModel"],
            resources: [.copy("Fixtures")]
        ),
    ],
    swiftLanguageModes: [.v5]
)
