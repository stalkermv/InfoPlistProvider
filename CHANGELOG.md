# Changelog

All notable changes to this project are documented in this file.

## Unreleased

First release, split out of SwiftUIConfiguration.

### Added

- A DocC catalog with an overview and a getting started article, and a CI job that builds it without warnings.
- `InfoPlistProvider`, a swift-configuration `ConfigProvider`.
- Reads an Info.plist (or any `[String: Any]`) with nested dot-separated keys, frozen at creation.
- `secretsSpecifier:` and `secretKeys:` to mark secret values.
- Throws `InfoPlistProvider.Error.infoDictionaryUnavailable` for a bundle without an Info.plist.
