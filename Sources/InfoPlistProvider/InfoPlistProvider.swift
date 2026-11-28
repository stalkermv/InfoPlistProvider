//
//  InfoPlistProvider.swift
//  InfoPlistProvider
//
//  Created by Valeriy Malishevskyi on 03.10.2026.
//

#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif
import Configuration
import PropertyListConfiguration

/// A configuration provider that reads values from an application's Info.plist file.
///
/// Use this provider to bridge Xcode build settings, xcconfig values, or custom Info.plist
/// entries into the configuration system. The provider works on all Apple platforms and
/// supports nested dictionaries using dot-separated keys: a `server` dictionary containing
/// `timeout` is read as `server.timeout`.
///
/// - Important: Values are frozen when the provider is created. Mutating the source dictionary
///   afterwards does not change what this provider returns, so two reads of an unchanged key
///   always agree.
public struct InfoPlistProvider: ConfigProvider {
    /// Errors that can occur while reading Info.plist data.
    public enum Error: Swift.Error, Sendable {
        /// The requested bundle does not expose an info dictionary.
        case infoDictionaryUnavailable(bundleIdentifier: String?)
        /// The value for the specified key could not be converted to the requested type.
        ///
        /// `actual` is the type of the stored value, never the value itself.
        case typeMismatch(key: String, expected: ConfigType, actual: Any.Type)
    }

    public let providerName: String = "InfoPlistProvider"

    private let lookup: FrozenPropertyListLookup

    /// Whether the bundle had an Info.plist. A missing one is an error; an empty one is not.
    private let isSourceAvailable: Bool
    private let bundleIdentifier: String?

    /// Creates a provider backed by a specific bundle.
    ///
    /// - Parameters:
    ///   - bundle: The bundle whose Info.plist should be queried. Defaults to `.main`.
    ///   - secretsSpecifier: Decides which keys are secret. It receives the dot-joined key and the
    ///     decoded content.
    public init(
        bundle: Bundle = .main,
        secretsSpecifier: SecretsSpecifier<String, ConfigContent> = .none
    ) {
        // Read raw, not localized: a build setting must not change with the user's language.
        let dictionary = bundle.infoDictionary
        self.bundleIdentifier = bundle.bundleIdentifier
        self.isSourceAvailable = dictionary != nil
        let list = dictionary.map { FrozenPropertyList(values: $0) } ?? FrozenPropertyList()
        self.lookup = FrozenPropertyListLookup(list, secretsSpecifier: secretsSpecifier)
    }

    /// Creates a provider backed by a custom Info.plist dictionary.
    ///
    /// - Parameters:
    ///   - infoDictionary: A dictionary mirroring an Info.plist payload. Nested dictionaries are
    ///     read by component, exactly as they are from a bundle.
    ///   - secretsSpecifier: Decides which keys are secret.
    public init(
        infoDictionary: [String: Any],
        secretsSpecifier: SecretsSpecifier<String, ConfigContent> = .none
    ) {
        self.bundleIdentifier = nil
        self.isSourceAvailable = true
        self.lookup = FrozenPropertyListLookup(
            FrozenPropertyList(values: infoDictionary),
            secretsSpecifier: secretsSpecifier
        )
    }

    /// Creates a provider treating `secretKeys` as secret.
    ///
    /// - Parameters:
    ///   - bundle: The bundle whose Info.plist should be queried. Defaults to `.main`.
    ///   - secretKeys: Keys to mark secret.
    public init(bundle: Bundle = .main, secretKeys: Set<String>) {
        self.init(bundle: bundle, secretsSpecifier: .specific(secretKeys))
    }

    /// Creates a provider treating `secretKeys` as secret, over a dictionary.
    public init(infoDictionary: [String: Any], secretKeys: Set<String>) {
        self.init(infoDictionary: infoDictionary, secretsSpecifier: .specific(secretKeys))
    }

    public func value(forKey key: AbsoluteConfigKey, type: ConfigType) throws -> LookupResult {
        try validateSource()
        return try Self.resolveThrough(lookup, key: key, type: type)
    }

    public func fetchValue(
        forKey key: AbsoluteConfigKey,
        type: ConfigType
    ) async throws -> LookupResult {
        try validateSource()
        return try Self.resolveThrough(lookup, key: key, type: type)
    }

    public func watchValue<Return>(
        forKey key: AbsoluteConfigKey,
        type: ConfigType,
        updatesHandler: nonisolated(nonsending) (
            _ updates: ConfigUpdatesAsyncSequence<Result<LookupResult, any Swift.Error>, Never>
        ) async throws -> Return
    ) async throws -> Return where Return: ~Copyable {
        try validateSource()
        return try await watchValueFromValue(forKey: key, type: type, updatesHandler: updatesHandler)
    }

    /// Resolves `key` through `lookup`, translating a lookup failure into this provider's error.
    static func resolveThrough(
        _ lookup: FrozenPropertyListLookup,
        key: AbsoluteConfigKey,
        type: ConfigType
    ) throws -> LookupResult {
        do {
            return try lookup.value(forKey: key, type: type)
        } catch let failure as FrozenLookupError {
            throw Self.publicError(for: failure, key: key, type: type)
        }
    }

    /// A malformed branch and a wrong-typed value both become ``Error/typeMismatch(key:expected:actual:)``.
    static func publicError(
        for failure: FrozenLookupError,
        key: AbsoluteConfigKey,
        type: ConfigType
    ) -> Error {
        let sourceType: Any.Type
        switch failure {
        case .typeMismatch(let type): sourceType = type
        case .malformedBranch(let type): sourceType = type
        }
        return .typeMismatch(
            key: FrozenPropertyListLookup.encode(key),
            expected: type,
            actual: sourceType
        )
    }

    public func snapshot() -> any ConfigSnapshot {
        Snapshot(lookup: lookup, isSourceAvailable: isSourceAvailable,
                 bundleIdentifier: bundleIdentifier)
    }

    public func watchSnapshot<Return>(
        updatesHandler: nonisolated(nonsending) (
            _ updates: ConfigUpdatesAsyncSequence<any ConfigSnapshot, Never>
        ) async throws -> Return
    ) async throws -> Return where Return: ~Copyable {
        try await watchSnapshotFromSnapshot(updatesHandler: updatesHandler)
    }

    private func validateSource() throws {
        guard isSourceAvailable else {
            throw Error.infoDictionaryUnavailable(bundleIdentifier: bundleIdentifier)
        }
    }
}

extension InfoPlistProvider {
    /// A snapshot over the same frozen values and lookup as the provider.
    struct Snapshot: ConfigSnapshot {
        let providerName: String = "InfoPlistProvider"

        private let lookup: FrozenPropertyListLookup
        private let isSourceAvailable: Bool
        private let bundleIdentifier: String?

        init(
            lookup: FrozenPropertyListLookup,
            isSourceAvailable: Bool,
            bundleIdentifier: String?
        ) {
            self.lookup = lookup
            self.isSourceAvailable = isSourceAvailable
            self.bundleIdentifier = bundleIdentifier
        }

        func value(forKey key: AbsoluteConfigKey, type: ConfigType) throws -> LookupResult {
            guard isSourceAvailable else {
                throw InfoPlistProvider.Error.infoDictionaryUnavailable(
                    bundleIdentifier: bundleIdentifier
                )
            }
            return try InfoPlistProvider.resolveThrough(lookup, key: key, type: type)
        }
    }
}
