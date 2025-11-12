// ============================================================================
// Swift Package Manager Binary Target Snippet
// ============================================================================
// Copy this into your app's Package.swift
// Replace the placeholders marked with SEARCH_REPLACE comments
// ============================================================================

// SEARCH_REPLACE: Replace TAG with your release tag (e.g., v1.0.0-ssh)
// SEARCH_REPLACE: Replace CHECKSUM_NMSSH with the SHA256 checksum from: swift package compute-checksum

.binaryTarget(
    name: "NMSSHXC",
    url: "https://github.com/darinj96/ssh-libs/releases/download/TAG/NMSSH.xcframework.zip",
    checksum: "CHECKSUM_NMSSH"
),

// ============================================================================
// If you also need libssh2 as a separate framework, add this:
// ============================================================================

.binaryTarget(
    name: "libssh2XC",
    url: "https://github.com/darinj96/ssh-libs/releases/download/TAG/libssh2.xcframework.zip",
    checksum: "CHECKSUM_LIBSSH2"
),

// ============================================================================
// Complete Example Package.swift
// ============================================================================

/*
// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "YourApp",
    platforms: [
        .macOS(.v10_13)
    ],
    products: [
        .library(
            name: "YourApp",
            targets: ["YourApp"]
        ),
    ],
    dependencies: [],
    targets: [
        .target(
            name: "YourApp",
            dependencies: ["NMSSHXC"]  // Add "libssh2XC" here if needed
        ),
        .binaryTarget(
            name: "NMSSHXC",
            url: "https://github.com/darinj96/ssh-libs/releases/download/v1.0.0-ssh/NMSSH.xcframework.zip",
            checksum: "CHECKSUM_NMSSH"
        ),
        // Uncomment if using separate libssh2:
        // .binaryTarget(
        //     name: "libssh2XC",
        //     url: "https://github.com/darinj96/ssh-libs/releases/download/v1.0.0-ssh/libssh2.xcframework.zip",
        //     checksum: "CHECKSUM_LIBSSH2"
        // ),
    ]
)
*/

