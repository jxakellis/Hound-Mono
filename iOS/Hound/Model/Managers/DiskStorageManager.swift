//
//  DiskStorageManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/21/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

// MARK: - Manager Dependencies

struct DiskStorageManagerDependencies {
    let fileManager: DiskStorageFileManaging
    let uuidProvider: DiskStorageUUIDProviding
}

extension DiskStorageManagerDependencies {
    static let live = DiskStorageManagerDependencies(
        fileManager: FileManager.default,
        uuidProvider: DiskStorageUUIDProvider()
    )
}

// MARK: - Dependency Protocols

protocol DiskStorageFileManaging {
    var temporaryDirectoryURL: URL { get }

    func url(
        for directory: FileManager.SearchPathDirectory,
        in domainMask: FileManager.SearchPathDomainMask,
        appropriateFor url: URL?,
        create shouldCreate: Bool
    ) throws -> URL
    func containerURL(forSecurityApplicationGroupIdentifier identifier: String) -> URL?
    func createDirectory(
        at url: URL,
        withIntermediateDirectories createIntermediates: Bool,
        attributes: [FileAttributeKey: Any]?
    ) throws
    func removeItem(at url: URL) throws
    func contents(atPath path: String) -> Data?
    func fileExists(atPath path: String, isDirectory: UnsafeMutablePointer<ObjCBool>?) -> Bool
}

extension FileManager: DiskStorageFileManaging {
    var temporaryDirectoryURL: URL {
        return temporaryDirectory
    }
}

protocol DiskStorageUUIDProviding {
    func uuidString() -> String
}

struct DiskStorageUUIDProvider: DiskStorageUUIDProviding {
    func uuidString() -> String {
        return UUID().uuidString
    }
}

// MARK: - Manager

final class DiskStorageManager: HoundManagerProtocol {

    // MARK: - Types

    enum Location: Hashable {
        case applicationSupport(subdirectories: [String], fileName: String)
        case caches(subdirectories: [String], fileName: String)
        case documents(subdirectories: [String], fileName: String)
        case temporary(subdirectories: [String], fileName: String)
        case sharedContainer(groupIdentifier: String, subdirectories: [String], fileName: String)
    }

    enum Directory: Hashable {
        case applicationSupport(subdirectories: [String])
        case caches(subdirectories: [String])
        case documents(subdirectories: [String])
        case temporary(subdirectories: [String])
        case sharedContainer(groupIdentifier: String, subdirectories: [String])
    }

    enum StoredItem: Hashable {
        case dogManager
        case dogIconManager(dogUUID: UUID)
        case offlineModeManager
        case globalTypes

        fileprivate var location: Location {
            switch self {
            case .dogManager:
                return .applicationSupport(
                    subdirectories: [StorageConstant.baseDirectory, StorageConstant.dogManagerDirectory],
                    fileName: StorageConstant.dogManagerFileName
                )
            case let .dogIconManager(dogUUID):
                return .applicationSupport(
                    subdirectories: [
                        StorageConstant.baseDirectory,
                        StorageConstant.dogIconManagerDirectory
                    ],
                    fileName: "\(dogUUID.uuidString).\(StorageConstant.dogIconManagerFileExtension)"
                )
            case .offlineModeManager:
                return .applicationSupport(
                    subdirectories: [StorageConstant.baseDirectory, StorageConstant.offlineModeManagerDirectory],
                    fileName: StorageConstant.offlineModeManagerFileName
                )
            case .globalTypes:
                return .applicationSupport(
                    subdirectories: [StorageConstant.baseDirectory, StorageConstant.globalTypesDirectory],
                    fileName: StorageConstant.globalTypesFileName
                )
            }
        }
    }

    enum StorageError: Swift.Error {
        case urlUnavailable(location: Location, underlyingError: Swift.Error?)
        case invalidFileName(fileName: String, location: Location, underlyingError: Swift.Error?)
        case invalidPathComponent(component: String, location: Location, underlyingError: Swift.Error?)
        case directoryCreationFailed(url: URL, underlyingError: Swift.Error?)
        case writeFailed(url: URL, underlyingError: Swift.Error?)
        case dataNotFound(url: URL, underlyingError: Swift.Error?)
        case readFailed(url: URL, underlyingError: Swift.Error?)
        case removeFailed(url: URL, underlyingError: Swift.Error?)

        var underlyingError: Swift.Error? {
            switch self {
            case let .urlUnavailable(_, underlyingError):
                return underlyingError
            case let .invalidFileName(_, _, underlyingError):
                return underlyingError
            case let .invalidPathComponent(_, _, underlyingError):
                return underlyingError
            case let .directoryCreationFailed(_, underlyingError):
                return underlyingError
            case let .writeFailed(_, underlyingError):
                return underlyingError
            case let .dataNotFound(_, underlyingError):
                return underlyingError
            case let .readFailed(_, underlyingError):
                return underlyingError
            case let .removeFailed(_, underlyingError):
                return underlyingError
            }
        }

        func logMessage(prefix: String) -> String {
            let underlyingDescription = String(describing: underlyingError)

            switch self {
            case let .urlUnavailable(location, _):
                return "\(prefix): URL unavailable for location \(location). underlyingError: \(underlyingDescription)"
            case let .invalidFileName(fileName, location, _):
                return "\(prefix): Invalid file name \(fileName) at location \(location). underlyingError: \(underlyingDescription)"
            case let .invalidPathComponent(component, location, _):
                return "\(prefix): Invalid path component \(component) at location \(location). underlyingError: \(underlyingDescription)"
            case let .directoryCreationFailed(url, _):
                return "\(prefix): Directory creation failed at \(url). underlyingError: \(underlyingDescription)"
            case let .writeFailed(url, _):
                return "\(prefix): Write failed at \(url). underlyingError: \(underlyingDescription)"
            case let .dataNotFound(url, _):
                return "\(prefix): Data not found at \(url). underlyingError: \(underlyingDescription)"
            case let .readFailed(url, _):
                return "\(prefix): Read failed at \(url). underlyingError: \(underlyingDescription)"
            case let .removeFailed(url, _):
                return "\(prefix): Remove failed at \(url). underlyingError: \(underlyingDescription)"
            }
        }
    }

    private enum Constant {
        static let pathSeparator = "/"
        static let fileNameSeparator = "_"
    }

    private enum StorageConstant {
        static let baseDirectory = "HoundStorage"
        static let dogManagerDirectory = "DogManager"
        static let dogIconManagerDirectory = "DogIconManager"
        static let offlineModeManagerDirectory = "OfflineModeManager"
        static let globalTypesDirectory = "GlobalTypes"
        static let dogManagerFileName = "dogManager.archive"
        static let dogIconManagerFileExtension = "png"
        static let offlineModeManagerFileName = "offlineModeManager.archive"
        static let globalTypesFileName = "globalTypes.archive"
    }

    private let directoryCreationLock = NSLock()
    private var ensuredDirectories: Set<URL> = []

    // MARK: - HoundManagerProtocol

    func initialize() {}

    // MARK: - Initialization

    static let shared = DiskStorageManager()

    private var dependencies: DiskStorageManagerDependencies

    private init() {
        dependencies = .live
    }

    init(dependencies: DiskStorageManagerDependencies) {
        self.dependencies = dependencies
    }

    // MARK: - Public

    @discardableResult
    func persist(_ item: StoredItem, data: Data) throws -> URL {
        return try persist(data: data, to: item.location)
    }

    func retrieve(_ item: StoredItem) throws -> Data {
        return try retrieve(from: item.location)
    }

    func remove(_ item: StoredItem) throws {
        try remove(at: item.location)
    }

    func fileExists(_ item: StoredItem) throws -> Bool {
        return try fileExists(at: item.location)
    }

    func url(for item: StoredItem) throws -> URL {
        return try url(for: item.location)
    }

    @discardableResult
    func persist(data: Data, to location: Location) throws -> URL {
        let fileURL = try url(for: location)
        let directoryURL = fileURL.deletingLastPathComponent()

        try ensureDirectoryExists(at: directoryURL)

        do {
            try data.write(to: fileURL, options: [.atomic])
        }
        catch {
            guard shouldRetryDirectoryCreation(after: error) else {
                throw StorageError.writeFailed(url: fileURL, underlyingError: error)
            }

            invalidateEnsuredDirectory(at: directoryURL)
            try ensureDirectoryExists(at: directoryURL)

            do {
                try data.write(to: fileURL, options: [.atomic])
            }
            catch {
                throw StorageError.writeFailed(url: fileURL, underlyingError: error)
            }
        }

        return fileURL
    }

    func retrieve(from location: Location) throws -> Data {
        let fileURL = try url(for: location)

        guard dependencies.fileManager.fileExists(atPath: fileURL.path, isDirectory: nil) else {
            throw StorageError.dataNotFound(url: fileURL, underlyingError: nil)
        }

        guard let data = dependencies.fileManager.contents(atPath: fileURL.path) else {
            throw StorageError.readFailed(url: fileURL, underlyingError: nil)
        }

        return data
    }

    func remove(at location: Location) throws {
        let fileURL = try url(for: location)

        guard dependencies.fileManager.fileExists(atPath: fileURL.path, isDirectory: nil) else {
            throw StorageError.dataNotFound(url: fileURL, underlyingError: nil)
        }

        do {
            try dependencies.fileManager.removeItem(at: fileURL)
        }
        catch {
            throw StorageError.removeFailed(url: fileURL, underlyingError: error)
        }
    }

    func fileExists(at location: Location) throws -> Bool {
        let fileURL = try url(for: location)
        return dependencies.fileManager.fileExists(atPath: fileURL.path, isDirectory: nil)
    }

    func createUniqueLocation(
        in directory: Directory,
        prefix: String? = nil,
        fileExtension: String? = nil
    ) -> Location {
        let fileName = makeUniqueFileName(prefix: prefix, fileExtension: fileExtension)

        switch directory {
        case let .applicationSupport(subdirectories):
            return .applicationSupport(subdirectories: subdirectories, fileName: fileName)
        case let .caches(subdirectories):
            return .caches(subdirectories: subdirectories, fileName: fileName)
        case let .documents(subdirectories):
            return .documents(subdirectories: subdirectories, fileName: fileName)
        case let .temporary(subdirectories):
            return .temporary(subdirectories: subdirectories, fileName: fileName)
        case let .sharedContainer(groupIdentifier, subdirectories):
            return .sharedContainer(
                groupIdentifier: groupIdentifier,
                subdirectories: subdirectories,
                fileName: fileName
            )
        }
    }

    func url(for location: Location) throws -> URL {
        let resolved = try resolveBaseURL(for: location)
        return resolved.directoryURL.appendingPathComponent(resolved.fileName)
    }

    // MARK: - Private

    private func resolveBaseURL(for location: Location) throws -> (directoryURL: URL, fileName: String) {
        switch location {
        case let .applicationSupport(subdirectories, fileName):
            let baseURL: URL
            do {
                baseURL = try dependencies.fileManager.url(
                    for: .applicationSupportDirectory,
                    in: .userDomainMask,
                    appropriateFor: nil,
                    create: true
                )
            }
            catch {
                throw StorageError.urlUnavailable(location: location, underlyingError: error)
            }
            return (
                try directoryURL(baseURL: baseURL, subdirectories: subdirectories, location: location),
                try validated(fileName: fileName, location: location)
            )
        case let .caches(subdirectories, fileName):
            let baseURL: URL
            do {
                baseURL = try dependencies.fileManager.url(
                    for: .cachesDirectory,
                    in: .userDomainMask,
                    appropriateFor: nil,
                    create: true
                )
            }
            catch {
                throw StorageError.urlUnavailable(location: location, underlyingError: error)
            }
            return (
                try directoryURL(baseURL: baseURL, subdirectories: subdirectories, location: location),
                try validated(fileName: fileName, location: location)
            )
        case let .documents(subdirectories, fileName):
            let baseURL: URL
            do {
                baseURL = try dependencies.fileManager.url(
                    for: .documentDirectory,
                    in: .userDomainMask,
                    appropriateFor: nil,
                    create: true
                )
            }
            catch {
                throw StorageError.urlUnavailable(location: location, underlyingError: error)
            }
            return (
                try directoryURL(baseURL: baseURL, subdirectories: subdirectories, location: location),
                try validated(fileName: fileName, location: location)
            )
        case let .temporary(subdirectories, fileName):
            let baseURL = dependencies.fileManager.temporaryDirectoryURL
            return (
                try directoryURL(baseURL: baseURL, subdirectories: subdirectories, location: location),
                try validated(fileName: fileName, location: location)
            )
        case let .sharedContainer(groupIdentifier, subdirectories, fileName):
            guard let baseURL = dependencies.fileManager.containerURL(forSecurityApplicationGroupIdentifier: groupIdentifier) else {
                throw StorageError.urlUnavailable(location: location, underlyingError: nil)
            }
            return (
                try directoryURL(baseURL: baseURL, subdirectories: subdirectories, location: location),
                try validated(fileName: fileName, location: location)
            )
        }
    }

    private func directoryURL(
        baseURL: URL,
        subdirectories: [String],
        location: Location
    ) throws -> URL {
        var directoryURL = baseURL
        let sanitizedComponents = try sanitized(subdirectories: subdirectories, location: location)
        for component in sanitizedComponents {
            directoryURL = directoryURL.appendingPathComponent(component)
        }
        return directoryURL
    }

    private func sanitized(subdirectories: [String], location: Location) throws -> [String] {
        return try subdirectories.compactMap { component -> String? in
            guard component.isEmpty == false else {
                return nil
            }
            guard component != "." && component != ".." else {
                throw StorageError.invalidPathComponent(component: component, location: location, underlyingError: nil)
            }
            guard component.contains(Constant.pathSeparator) == false else {
                throw StorageError.invalidPathComponent(component: component, location: location, underlyingError: nil)
            }
            return component
        }
    }

    private func validated(fileName: String, location: Location) throws -> String {
        guard fileName.isEmpty == false else {
            throw StorageError.invalidFileName(fileName: fileName, location: location, underlyingError: nil)
        }
        guard fileName.contains(Constant.pathSeparator) == false else {
            throw StorageError.invalidFileName(fileName: fileName, location: location, underlyingError: nil)
        }
        guard fileName != "." && fileName != ".." else {
            throw StorageError.invalidFileName(fileName: fileName, location: location, underlyingError: nil)
        }
        return fileName
    }

    private func makeUniqueFileName(prefix: String?, fileExtension: String?) -> String {
        let identifier = dependencies.uuidProvider.uuidString()
        var components: [String] = []
        if let prefix, prefix.isEmpty == false, prefix.contains(Constant.pathSeparator) == false {
            components.append(prefix)
        }
        components.append(identifier)
        var fileName = components.joined(separator: Constant.fileNameSeparator)
        if var fileExtension, fileExtension.isEmpty == false {
            if fileExtension.hasPrefix(".") {
                fileExtension.removeFirst()
            }
            if fileExtension.isEmpty == false, fileExtension.contains(Constant.pathSeparator) == false {
                fileName += ".\(fileExtension)"
            }
        }
        return fileName
    }

    private func ensureDirectoryExists(at directoryURL: URL) throws {
        let standardizedDirectoryURL = directoryURL.standardizedFileURL

        directoryCreationLock.lock()
        defer { directoryCreationLock.unlock() }

        if ensuredDirectories.contains(standardizedDirectoryURL) {
            return
        }

        var isDirectory: ObjCBool = false
        if dependencies.fileManager.fileExists(atPath: standardizedDirectoryURL.path, isDirectory: &isDirectory) {
            guard isDirectory.boolValue else {
                throw StorageError.directoryCreationFailed(url: standardizedDirectoryURL, underlyingError: nil)
            }

            ensuredDirectories.insert(standardizedDirectoryURL)
            return
        }

        do {
            try dependencies.fileManager.createDirectory(
                at: standardizedDirectoryURL,
                withIntermediateDirectories: true,
                attributes: nil
            )
        }
        catch {
            throw StorageError.directoryCreationFailed(url: standardizedDirectoryURL, underlyingError: error)
        }

        ensuredDirectories.insert(standardizedDirectoryURL)
    }

    private func invalidateEnsuredDirectory(at directoryURL: URL) {
        let standardizedDirectoryURL = directoryURL.standardizedFileURL

        directoryCreationLock.lock()
        ensuredDirectories.remove(standardizedDirectoryURL)
        directoryCreationLock.unlock()
    }

    private func shouldRetryDirectoryCreation(after error: Swift.Error) -> Bool {
        let nsError = error as NSError
        guard nsError.domain == NSCocoaErrorDomain else {
            return false
        }
        return nsError.code == NSFileNoSuchFileError
    }
}

// MARK: - Location Convenience

extension DiskStorageManager.Location {
    static func applicationSupportFile(named fileName: String, subdirectories: [String] = []) -> DiskStorageManager.Location {
        return .applicationSupport(subdirectories: subdirectories, fileName: fileName)
    }

    static func cachesFile(named fileName: String, subdirectories: [String] = []) -> DiskStorageManager.Location {
        return .caches(subdirectories: subdirectories, fileName: fileName)
    }

    static func documentsFile(named fileName: String, subdirectories: [String] = []) -> DiskStorageManager.Location {
        return .documents(subdirectories: subdirectories, fileName: fileName)
    }

    static func temporaryFile(named fileName: String, subdirectories: [String] = []) -> DiskStorageManager.Location {
        return .temporary(subdirectories: subdirectories, fileName: fileName)
    }

    static func sharedContainerFile(
        named fileName: String,
        groupIdentifier: String,
        subdirectories: [String] = []
    ) -> DiskStorageManager.Location {
        return .sharedContainer(groupIdentifier: groupIdentifier, subdirectories: subdirectories, fileName: fileName)
    }
}
