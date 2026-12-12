# ``InfoPlistProvider``

A swift-configuration provider that reads values from an app's Info.plist.

## Overview

Use it with any `ConfigReader`, or with SwiftUIConfiguration to read the values in SwiftUI views. Nested dictionaries are read with dot-separated keys: a `server` dictionary containing `timeout` is `server.timeout`.

```swift
import Configuration
import InfoPlistProvider

let reader = ConfigReader(provider: InfoPlistProvider(secretKeys: ["api.token"]))
let timeout = reader.int(forKey: "server.timeout", default: 30)
```

Values are copied when the provider is created; later changes are not observed. They are read from the raw Info.plist, not the localized one. For Xcode build settings with localized overrides, see `XcodeConfigProvider`.

## Topics

### Essentials

- <doc:GettingStarted>

### The provider

- ``InfoPlistProvider``
- ``InfoPlistProvider/Error``
