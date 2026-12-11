// swift-tools-version: 6.2
// Pins swift-openapi-generator for `pnpm gen`, which runs it from here to write
// the Swift API types into Contracts and the client into APIClient. Nothing in
// the app depends on this package.
import PackageDescription

let package = Package(
    name: "OpenAPIGenerator",
    dependencies: [
        .package(url: "https://github.com/apple/swift-openapi-generator", exact: "1.14.4")
    ],
    targets: []
)
