// swift-tools-version: 6.0

import PackageDescription

let package = Package(
  name: "BlinkNative",
  platforms: [
    .macOS(.v13)
  ],
  products: [
    .library(
      name: "BlinkCore",
      targets: ["BlinkCore"]
    ),
    .executable(
      name: "BlinkNative",
      targets: ["BlinkNative"]
    ),
    .executable(
      name: "BlinkCoreChecks",
      targets: ["BlinkCoreChecks"]
    ),
  ],
  targets: [
    .target(
      name: "BlinkCore"
    ),
    .executableTarget(
      name: "BlinkNative",
      dependencies: ["BlinkCore"]
    ),
    .executableTarget(
      name: "BlinkCoreChecks",
      dependencies: ["BlinkCore"]
    ),
  ]
)
