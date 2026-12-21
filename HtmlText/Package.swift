// swift-tools-version: 6.4
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "HtmlText",
    platforms: [.iOS(.v27), .macOS(.v27), .tvOS(.v27), .watchOS(.v27), .visionOS(.v27)],
    products: [
        .library(name: "HtmlText", targets: ["HtmlText"]),
    ],
    targets: [
        .target(name: "HtmlText"),
    ],
    swiftLanguageModes: [.v5]
)
