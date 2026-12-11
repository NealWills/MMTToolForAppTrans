// swift-tools-version:5.9
import PackageDescription

let package = Package(
	name: "MMTToolForAppTrans",
	platforms: [
		.iOS(.v13)
	],
	products: [
		.library(name: "MMTToolForAppTrans", targets: ["MMTToolForAppTrans"])
	],
	dependencies: [
		.package(url: "https://github.com/Tencent/wcdb.git", from: "2.1.16")
	],
	targets: [
		.target(
			name: "MMTToolForAppTrans",
			dependencies: [
				.product(name: "WCDBSwift", package: "wcdb")
			],
			path: "MMTToolForAppTrans/Classes"
		)
	]
)