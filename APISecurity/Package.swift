// swift-tools-version: 6.4
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "APISecurity",

    platforms: [
        .iOS(.v16)
    ],

    products: [
        .library(
            name: "SecurityContracts",
            targets: ["SecurityContracts"]
        ),

        .library(
            name: "APISecurity",
            targets: ["APISecurity"]
        )
    ],

    targets: [
        .target(
            name: "SecurityContracts"
        ),

        .target(
            name: "APISecurity",
            dependencies: [
                "SecurityContracts"
            ]
        ),

        .testTarget(
            name: "APISecurityTests",
            dependencies: [
                "APISecurity",
                "SecurityContracts"
            ]
        )
    ]
)

//let package = Package(
//    name: "APISecurity",
//    products: [
//        // Products define the executables and libraries a package produces, making them visible to other packages.
//        // Protocols and errors only. Feature/client code depends on this.
//        .library(
//            name: "SecurityContracts",
//            targets: ["SecurityContracts"]
//        ),
//        // Concrete implementation. Only the app's composition root depends on this.
//        .library(
//            name: "APISecurity",
//            targets: ["APISecurity"]
//        ),
//    ],
//    targets: [
//        // Targets are the basic building blocks of a package, defining a module or a test suite.
//        // Targets can depend on other targets in this package and products from dependencies.
//        .target(
//            name: "APISecurity",
//            dependencies: ["SecurityContracts"],
//            swiftSettings: [
//                .enableUpcomingFeature("ApproachableConcurrency"),
//            ],
//        ),
//        .target(
//            name: "SecurityContracts",
//            swiftSettings: [
//                .enableUpcomingFeature("ApproachableConcurrency"),
//            ],
//        ),
//        
//        .testTarget(
//            name: "APISecurityTests",
//            dependencies: ["APISecurity", "SecurityContracts"],
//            swiftSettings: [
//                .enableUpcomingFeature("ApproachableConcurrency"),
//            ],
//        ),
//    ]
//)
