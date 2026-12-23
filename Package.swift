// swift-tools-version: 5.9
//
//  Package.swift
//  Spyfy
//
//  Created by BOniani on 24/11/2026.
//

import PackageDescription

let package = Package(
    name: "Spyfy",
    platforms: [.iOS(.v16)],
    products: [
        .library(name: "Spyfy", targets: ["Spyfy"]),
    ],
    targets: [
        .target(name: "Spyfy", resources: [.process("Resources")]),
        .testTarget(name: "SpyfyTests", dependencies: ["Spyfy"]),
    ]
)
