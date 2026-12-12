# Getting started

Read Info.plist entries through a configuration reader.

## Add the package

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

## Read a value

Create the provider from the main bundle, or from any other bundle or dictionary, and give it to a `ConfigReader`:

```swift
let provider = InfoPlistProvider(secretKeys: ["api.token"])
let reader = ConfigReader(provider: provider)
let timeout = reader.int(forKey: "server.timeout", default: 30)
```

## Errors

A bundle without an Info.plist throws ``InfoPlistProvider/Error/infoDictionaryUnavailable(bundleIdentifier:)``. A value of the wrong type throws ``InfoPlistProvider/Error/typeMismatch(key:expected:actual:)``, which names the key and the types, never the value.
