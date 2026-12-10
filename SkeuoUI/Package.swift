// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SkeuoUI",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "SkeuoUI", targets: ["SkeuoUI"])
    ],
    targets: [
        .target(name: "SkeuoUI", path: "Sources/SkeuoUI")
    ]
)
