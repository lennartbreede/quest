// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "quest",
  targets: [
    .executableTarget(name: "QuestDemo"),
    .testTarget(name: "QuestDemoTests", dependencies: ["QuestDemo"]),
  ]
)
