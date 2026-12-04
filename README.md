# InfoPlistProvider

A [swift-configuration](https://github.com/apple/swift-configuration) `ConfigProvider` that reads
values from an app's Info.plist. Use it with any `ConfigReader`, or with SwiftUIConfiguration to
read the values in SwiftUI views.

## Requirements

- Swift 6.2+
- iOS 18 / macOS 15 / tvOS 18 / watchOS 11 / visionOS 2
- [swift-configuration](https://github.com/apple/swift-configuration) 1.2.1+

## Installation

The package has no tagged release yet, so depend on the `main` branch:

```swift
dependencies: [
    .package(url: "https://github.com/stalkermv/InfoPlistProvider.git", branch: "main")
],
targets: [
    .target(
        name: "YourApp",
        dependencies: [
            .product(name: "InfoPlistProvider", package: "InfoPlistProvider")
        ]
    )
]
```

## Usage

```swift
import Configuration
import InfoPlistProvider

let reader = ConfigReader(provider: InfoPlistProvider(secretKeys: ["api.token"]))
let timeout = reader.int(forKey: "server.timeout", default: 30)
```

- Nested dictionaries are read with dot-separated keys: a `server` dictionary containing
  `timeout` is `server.timeout`.
- Values are copied when the provider is created; later changes are not observed.
- Values are read from the raw Info.plist, not the localized one.
- A bundle without an Info.plist throws `InfoPlistProvider.Error.infoDictionaryUnavailable`.
- A value of the wrong type throws `typeMismatch`, which names the key and type, never the value.

For Xcode build settings with localized overrides, see `XcodeConfigProvider`.

## License

MIT. See [LICENSE](LICENSE).
