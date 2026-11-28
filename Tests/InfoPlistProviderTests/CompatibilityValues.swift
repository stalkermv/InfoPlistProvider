//
//  CompatibilityValues.swift
//  InfoPlistProviderTests
//
//  Created by Valeriy Malishevskyi on 28.11.2026.
//

import Foundation
import Testing

/// The values upstream `ProviderCompatTest` expects, as native property-list values keyed by
/// their dot-joined key.
enum CompatibilityValues {
    static var flat: [String: Any] {
        let magic = Data([0x6d, 0x61, 0x67, 0x69, 0x63])
        let magic2 = Data([0x6d, 0x61, 0x67, 0x69, 0x63, 0x32])
        return [
            "string": "Hello",
            "other.string": "Other Hello",
            "int": 42,
            "other.int": 24,
            "double": 3.14,
            "other.double": 2.72,
            "bool": true,
            "other.bool": false,
            "bytes": magic,
            "other.bytes": magic2,
            "stringy.array": ["Hello", "World"],
            "other.stringy.array": ["Hello", "Swift"],
            "inty.array": [42, 24],
            "other.inty.array": [16, 32],
            "doubly.array": [3.14, 2.72],
            "other.doubly.array": [0.9, 1.8],
            "booly.array": [true, false],
            "other.booly.array": [false, true, true],
            "byteChunky.array": [magic, magic2],
            "other.byteChunky.array": [magic, magic2, magic],
        ]
    }

    /// The same values as nested dictionaries: `"other.string"` becomes `other` → `string`.
    static var nested: [String: Any] {
        var root: [String: Any] = [:]
        for (key, value) in flat {
            insert(value, at: key.split(separator: ".").map(String.init), in: &root)
        }
        return root
    }

    private static func insert(_ value: Any, at path: [String], in root: inout [String: Any]) {
        guard let key = path.first else { return }
        guard path.count > 1 else {
            root[key] = value
            return
        }
        var child = root[key] as? [String: Any] ?? [:]
        insert(value, at: Array(path.dropFirst()), in: &child)
        root[key] = child
    }
}

extension Bundle {
    /// The localized fixture bundle shipped with the tests.
    static func fixture() throws -> Bundle {
        let url = try #require(Bundle.module.url(forResource: "BundleFixture", withExtension: "bundle"))
        return try #require(Bundle(url: url))
    }
}
