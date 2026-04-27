// swift-tools-version: 6.1
import PackageDescription

let package = Package(
    name: "contactsdotapp-cli",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "contacts", targets: ["contacts"]),
        .library(name: "ContactsCore", targets: ["ContactsCore"]),
        .library(name: "ContactsStoreContacts", targets: ["ContactsStoreContacts"]),
        .library(name: "ContactsTUI", targets: ["ContactsTUI"])
    ],
    targets: [
        .target(
            name: "ContactsCore",
            dependencies: []
        ),
        .target(
            name: "ContactsStoreContacts",
            dependencies: ["ContactsCore"],
            linkerSettings: [
                .linkedFramework("Contacts")
            ]
        ),
        .target(
            name: "ContactsTUI",
            dependencies: ["ContactsCore"]
        ),
        .executableTarget(
            name: "contacts",
            dependencies: ["ContactsCore", "ContactsStoreContacts", "ContactsTUI"]
        ),
        .testTarget(
            name: "ContactsCoreTests",
            dependencies: ["ContactsCore"]
        ),
        .testTarget(
            name: "ContactsStoreContactsTests",
            dependencies: ["ContactsCore", "ContactsStoreContacts"]
        ),
        .testTarget(
            name: "ContactsTUITests",
            dependencies: ["ContactsCore", "ContactsTUI"]
        ),
        .testTarget(
            name: "ContactsCLITests",
            dependencies: ["contacts", "ContactsCore"]
        )
    ]
)
