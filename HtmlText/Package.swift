// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "HtmlText",
    platforms: [.iOS("27.0"), .macOS("27.0"), .tvOS("27.0"), .watchOS("27.0"), .visionOS("27.0")],
    products: [
        .library(name: "HtmlText", targets: ["HtmlText"]),
    ],
    targets: [
        .target(name: "HtmlText"),
    ]
)
