// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "InfoPlistProvider",
    platforms: [.iOS(.v18), .macOS(.v15), .tvOS(.v18), .watchOS(.v11), .visionOS(.v2)],
    products: [
        .library(name: "InfoPlistProvider", targets: ["InfoPlistProvider"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-configuration.git", from: "1.2.1"),
        // Follows main while in development; switch to a version once tagged.
        .package(url: "https://github.com/stalkermv/PropertyListConfiguration.git", branch: "main"),
        // Documentation generation
        .package(url: "https://github.com/apple/swift-docc-plugin", from: "1.4.0"),
    ],
    targets: [
        .target(
            name: "InfoPlistProvider",
            dependencies: [
                .product(name: "Configuration", package: "swift-configuration"),
                .product(name: "PropertyListConfiguration", package: "PropertyListConfiguration"),
            ]
        ),
        .testTarget(
            name: "InfoPlistProviderTests",
            dependencies: [
                "InfoPlistProvider",
                .product(name: "ConfigurationTesting", package: "swift-configuration"),
            ],
            resources: [.copy("Fixtures/BundleFixture.bundle")]
        ),
    ]
)
