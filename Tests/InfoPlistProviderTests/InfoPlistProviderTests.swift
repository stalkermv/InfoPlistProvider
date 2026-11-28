//
//  InfoPlistProviderTests.swift
//  InfoPlistProviderTests
//
//  Created by Valeriy Malishevskyi on 03.10.2026.
//

import Configuration
import ConfigurationTesting
import Foundation
import Testing
@testable import InfoPlistProvider

@Suite("InfoPlistProvider")
struct InfoPlistProviderTests {
    private let provider = InfoPlistProvider(
        infoDictionary: [
            "API_ENDPOINT": "https://example.com",
            "API_PORT": NSNumber(value: 8080),
            "API_TIMEOUT": NSNumber(value: 2.5),
            "API_ENABLED": NSNumber(value: true),
            "ALLOWED_HOSTS": ["api.example.com", "cdn.example.com"],
            "RETRY_DELAYS": [NSNumber(value: 1), NSNumber(value: 3)],
            "server": ["timeout": 30],
        ],
        secretKeys: ["API_ENDPOINT"]
    )

    @Test("Reads scalars, arrays and nested keys through a ConfigReader")
    func readsValues() {
        let reader = ConfigReader(provider: provider)
        #expect(reader.string(forKey: "API_ENDPOINT", default: "") == "https://example.com")
        #expect(reader.int(forKey: "API_PORT", default: 0) == 8080)
        #expect(reader.double(forKey: "API_TIMEOUT", default: 0) == 2.5)
        #expect(reader.bool(forKey: "API_ENABLED", default: false))
        #expect(reader.stringArray(forKey: "ALLOWED_HOSTS", default: []) == ["api.example.com", "cdn.example.com"])
        #expect(reader.intArray(forKey: "RETRY_DELAYS", default: []) == [1, 3])
        #expect(reader.int(forKey: "server.timeout", default: 0) == 30)
        #expect(reader.string(forKey: "MISSING", default: "default") == "default")
    }

    @Test("A type mismatch names the key and type but not the value")
    func typeMismatch() {
        #expect {
            try provider.value(forKey: AbsoluteConfigKey(["API_PORT"]), type: .string)
        } throws: { error in
            guard case .typeMismatch(let key, let expected, _) = error as? InfoPlistProvider.Error else {
                return false
            }
            return key == "API_PORT" && expected == .string && !String(describing: error).contains("8080")
        }
    }

    @Test("Secret keys are marked secret")
    func secretKeys() throws {
        let result = try provider.value(forKey: AbsoluteConfigKey(["API_ENDPOINT"]), type: .string)
        #expect(result.value?.isSecret == true)
        let other = try provider.value(forKey: AbsoluteConfigKey(["API_PORT"]), type: .int)
        #expect(other.value?.isSecret == false)
    }

    @Test("Values are frozen when the provider is created")
    func frozenValues() throws {
        let source = NSMutableDictionary()
        source["value"] = "before"
        let provider = InfoPlistProvider(infoDictionary: source as! [String: Any])
        source["value"] = "after"

        let key = AbsoluteConfigKey(["value"])
        #expect(try provider.value(forKey: key, type: .string).value?.content == .string("before"))
        #expect(try provider.snapshot().value(forKey: key, type: .string).value?.content == .string("before"))
    }

    @Test("Passes the upstream provider compatibility suite")
    func compatibility() async throws {
        let provider = InfoPlistProvider(infoDictionary: CompatibilityValues.nested)
        try await ProviderCompatTest(provider: provider).runTest()
    }

    @Test("Reads the raw, not the localized, Info.plist value of a bundle")
    func readsRawBundleValues() throws {
        let provider = InfoPlistProvider(bundle: try Bundle.fixture())
        let value = try provider.value(forKey: AbsoluteConfigKey(["overridden.value"]), type: .string)
        #expect(value.value?.content == .string("RAW-OVERRIDDEN-VALUE"))
    }

    @Test("A bundle without an Info dictionary throws; an empty one has no values")
    func unavailableBundle() throws {
        final class UnavailableBundle: Bundle, @unchecked Sendable {
            override var infoDictionary: [String: Any]? { nil }
        }
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("InfoPlistProvider-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let key = AbsoluteConfigKey(["anything"])

        let unavailable = InfoPlistProvider(bundle: try #require(UnavailableBundle(path: directory.path)))
        #expect(throws: InfoPlistProvider.Error.self) { try unavailable.value(forKey: key, type: .string) }
        #expect(throws: InfoPlistProvider.Error.self) { try unavailable.snapshot().value(forKey: key, type: .string) }

        // A separate directory: Foundation caches bundles by path.
        let emptyDirectory = directory.appendingPathComponent("Empty.bundle")
        try FileManager.default.createDirectory(at: emptyDirectory, withIntermediateDirectories: true)
        try Data("<plist version=\"1.0\"><dict/></plist>".utf8)
            .write(to: emptyDirectory.appendingPathComponent("Info.plist"))
        let empty = InfoPlistProvider(bundle: try #require(Bundle(url: emptyDirectory)))
        #expect(try empty.value(forKey: key, type: .string).value == nil)
    }
}
