// swift-tools-version: 6.0

import PackageDescription

let package = Package(
	name: "PaginationKit",
	platforms: [
		.iOS(.v15),
		.macOS(.v12),
		.tvOS(.v15),
		.watchOS(.v8)
	],
	products: [
		.library(
			name: "PaginationKit",
			targets: ["PaginationKit"]
		)
	],
	targets: [
		.target(
			name: "PaginationKit"
		),
		.testTarget(
			name: "PaginationKitTests",
			dependencies: ["PaginationKit"]
		)
	]
)
