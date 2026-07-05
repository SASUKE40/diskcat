// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "DiskCat",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "DiskCat", targets: ["DiskCat"])
    ],
    targets: [
        .executableTarget(
            name: "DiskCat",
            path: "Sources/DiskCat"
        )
    ]
)
