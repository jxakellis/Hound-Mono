//
//  SnapshotStore.swift
//  HoundConstants
//
//  Created by Jonathan Xakellis on 9/30/25.
//

import Foundation

#if canImport(WidgetKit)
import WidgetKit
#endif

public struct SnapshotStore<Snapshot: Codable> {
    public enum StoreError: Error {
        case userDefaultsUnavailable
        case encodingFailed(underlyingError: Error)
    }

    private let userDefaults: UserDefaults?
    private let storageKey: String
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    public init(
        userDefaults: UserDefaults?,
        storageKey: String,
        encoder: JSONEncoder = SnapshotStore.defaultEncoder(),
        decoder: JSONDecoder = SnapshotStore.defaultDecoder()
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
        self.encoder = encoder
        self.decoder = decoder
    }

    public func loadSnapshot() -> Snapshot? {
        guard let userDefaults,
              let data = userDefaults.data(forKey: storageKey) else { return nil }
        return try? decoder.decode(Snapshot.self, from: data)
    }

    public func persist(snapshot: Snapshot) throws {
        guard let userDefaults else { throw StoreError.userDefaultsUnavailable }
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        }
        catch {
            throw StoreError.encodingFailed(underlyingError: error)
        }
    }

    public static func defaultEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    public static func defaultDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
