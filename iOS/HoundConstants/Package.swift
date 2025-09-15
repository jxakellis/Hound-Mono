// swift-tools-version: 6.1
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "HoundConstants",
    platforms: [
        .iOS(.v15)
    ],
    products: [
        .library(
            name: "HoundConstants",
            targets: ["HoundConstants"]
        )
    ],
    targets: [
        .target(
            name: "HoundConstants",
            path: "Sources"
        )
    ]
)
