//
//  Dungeon+Document.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/11/26.
//

import Foundation
import OrderedCollections
import SwiftUI
import UniformTypeIdentifiers

// 💬 FB22416519: ReferenceFileDocument is marked @preconcurrency, but we need Dungeon to be @MainActor so that we can,
// y'know, use it. Since none of the ReferenceFileDocument methods are async, and all nonisolated, there's no obvious
// way to actually implement this in Swift 6's language model right now.

extension Dungeon: @preconcurrency ReferenceFileDocument {
    static let readableContentTypes: [UTType] = [.dungeon]

    enum Path: String {
        case cameras = "Cameras.json"
        case dungeon = "Dungeon.json"
        case maps = "Maps.json"
        case mapsDir = "Maps"
        case tokens = "Tokens.json"
        case tokensDir = "Tokens"
    }

    struct Snapshot {
        let camerasData: Data
        let dungeonData: Data
        let mapsData: Data
        let mapsFileWrapper: FileWrapper
        let tokensData: Data
        let tokensFileWrapper: FileWrapper
    }

    convenience init(configuration: ReadConfiguration) throws {
        try self.init(fileWrapper: configuration.file)
    }

    /// Creates a dungeon and initializes it with the contents of a file.
    /// - Parameter fileWrapper: File Wrapper containing the saved dungeon.
    convenience init(fileWrapper: FileWrapper) throws {
        guard let fileWrappers = fileWrapper.fileWrappers else {
            throw CocoaError(.fileReadCorruptFile)
        }

        // Parse top-level data.
        guard let dungeonData = fileWrappers[Path.dungeon.rawValue]?.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        try self.init(from: dungeonData)

        // Cameras, which a document saved before they had a file of their own holds in the top-level data.
        if let camerasData = fileWrappers[Path.cameras.rawValue]?.regularFileContents {
            cameras = try JSONDecoder().decode(Cameras.self, from: camerasData)
        }

        // Maps.
        guard let mapsData = fileWrappers[Path.maps.rawValue]?.regularFileContents,
              let mapsFileWrappers = fileWrappers[Path.mapsDir.rawValue]?.fileWrappers
        else {
            throw CocoaError(.fileReadCorruptFile)
        }

        maps = try JSONDecoder().decode(OrderedDictionary<Key, Map>.self, from: mapsData)
        for key in maps.keys {
            try maps.updateValue(forKey: key) { map in
                guard let filename = map.fileWrapper.filename,
                      let fileWrapper = mapsFileWrappers[filename]
                else {
                    throw CocoaError(.fileReadCorruptFile)
                }

                map.fileWrapper = fileWrapper
            }
        }

        // Tokens.
        guard let tokensData = fileWrappers[Path.tokens.rawValue]?.regularFileContents,
              let tokensFileWrappers = fileWrappers[Path.tokensDir.rawValue]?.fileWrappers
        else {
            throw CocoaError(.fileReadCorruptFile)
        }

        tokens = try JSONDecoder().decode(OrderedDictionary<Key, Token>.self, from: tokensData)
        for key in tokens.keys {
            try tokens.updateValue(forKey: key) { token in
                guard let filename = token.fileWrapper.filename,
                      let fileWrapper = tokensFileWrappers[filename]
                else {
                    throw CocoaError(.fileReadCorruptFile)
                }

                token.fileWrapper = fileWrapper
            }
        }
    }

    func snapshot(contentType: UTType) throws -> Snapshot {
        guard contentType == .dungeon else {
            preconditionFailure("snapshot(contentType:) called with unexpected \(contentType.identifier)")
        }

        let mapsFileWrapper = FileWrapper(directoryWithFileWrappers: [:])
        for map in maps.values {
            map.fileWrapper.filename = mapsFileWrapper.addFileWrapper(map.fileWrapper)
        }

        let tokensFileWrapper = FileWrapper(directoryWithFileWrappers: [:])
        for token in tokens.values {
            token.fileWrapper.filename = tokensFileWrapper.addFileWrapper(token.fileWrapper)
        }

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        return try Snapshot(
            camerasData: encoder.encode(cameras),
            dungeonData: encoder.encode(self),
            mapsData: encoder.encode(maps),
            mapsFileWrapper: mapsFileWrapper,
            tokensData: encoder.encode(tokens),
            tokensFileWrapper: tokensFileWrapper,
        )
    }

    func fileWrapper(snapshot: Snapshot, configuration: WriteConfiguration) throws -> FileWrapper {
        try fileWrapper(snapshot: snapshot, existingFile: configuration.existingFile)
    }

    /// Serializes a document snapshot to a file wrapper.
    /// - Parameters:
    ///   - snapshot: The document snapshot to save.
    ///   - existingFile: The file wrapper containing the current document content. `nil` if the document is unsaved.
    /// - Returns: Newly created FileWrapper.
    func fileWrapper(snapshot: Snapshot, existingFile _: FileWrapper?) throws -> FileWrapper {
        FileWrapper(directoryWithFileWrappers: [
            Path.cameras.rawValue: FileWrapper(regularFileWithContents: snapshot.camerasData),
            Path.dungeon.rawValue: FileWrapper(regularFileWithContents: snapshot.dungeonData),
            Path.maps.rawValue: FileWrapper(regularFileWithContents: snapshot.mapsData),
            Path.mapsDir.rawValue: snapshot.mapsFileWrapper,
            Path.tokens.rawValue: FileWrapper(regularFileWithContents: snapshot.tokensData),
            Path.tokensDir.rawValue: snapshot.tokensFileWrapper,
        ])
    }
}
