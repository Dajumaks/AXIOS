// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "Axios",
    products: [
        .executable(
            name: "Axios",
            targets: ["Axios"]
        )
    ],
    targets: [
        .systemLibrary(
            name: "CSQLite",
            pkgConfig: "sqlite3",
            providers: [
                .apt(["libsqlite3-dev"])
            ]
        ),

        .target(
            name: "AxiosCore",
            dependencies: ["CSQLite"],
            resources: [
                .process("Resources")
            ]
        ),

        .executableTarget(
            name: "Axios",
            dependencies: ["AxiosCore"]
        ),

        .testTarget(
            name: "AxiosTests",
            dependencies: ["AxiosCore"]
        )
    ]
)
