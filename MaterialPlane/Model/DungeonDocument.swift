//
//  Dungeon+Document.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/11/26.
//

import Combine
import Foundation
import OrderedCollections
import SwiftUI
import UniformTypeIdentifiers

final class DungeonDocument: ObservableObject, ReferenceFileDocument {
    static let readableContentTypes: [UTType] = [.dungeon]

    enum Path: String {
        case dungeon = "Dungeon.json"
        case maps = "Maps.json"
        case mapsDir = "Maps"
        case tokens = "Tokens.json"
        case tokensDir = "Tokens"
    }

    struct Snapshot {
        #if false
        let dungeonData: Data
        let mapsData: Data
        let mapsFileWrapper: FileWrapper
        let tokensData: Data
        let tokensFileWrapper: FileWrapper
        #endif
    }

    /// Nonisolated representation of Dungeon's JSON-encoded fields, used to defer
    /// creation of the `@MainActor` Dungeon until first access.
    private struct DungeonJSON: Decodable {
        let gridSize: CGSize
        let camera: Dungeon.Cameras
        let selection: OrderedSet<Dungeon.Key>
    }

    private enum Source {
        case new
        case resolved(Dungeon)
        case pending(DungeonJSON, OrderedDictionary<Dungeon.Key, Map>, OrderedDictionary<Dungeon.Key, Token>)
    }

    private var source: Source

    @MainActor var dungeon: Dungeon {
        switch source {
        case .new:
            let dungeon = Dungeon()
            source = .resolved(dungeon)
            return dungeon
        case .resolved(let dungeon):
            return dungeon
        case .pending(let json, let maps, let tokens):
            let dungeon = Dungeon(
                gridSize: json.gridSize,
                camera: json.camera,
                maps: maps,
                tokens: tokens,
                selection: json.selection
            )
            source = .resolved(dungeon)
            return dungeon
        }
    }

    init() {
        source = .new
    }

    convenience init(configuration: ReadConfiguration) throws {
        try self.init(fileWrapper: configuration.file)
    }

    /// Creates a dungeon and initializes it with the contents of a file.
    /// - Parameter fileWrapper: File Wrapper containing the saved dungeon.
    init(fileWrapper: FileWrapper) throws {
        guard let fileWrappers = fileWrapper.fileWrappers else {
            throw CocoaError(.fileReadCorruptFile)
        }

        // Parse top-level data.
        guard let dungeonData = fileWrappers[Path.dungeon.rawValue]?.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }

        // Maps.
        guard let mapsData = fileWrappers[Path.maps.rawValue]?.regularFileContents,
              let mapsFileWrappers = fileWrappers[Path.mapsDir.rawValue]?.fileWrappers
        else {
            throw CocoaError(.fileReadCorruptFile)
        }

        var maps = try JSONDecoder().decode(OrderedDictionary<Dungeon.Key, Map>.self, from: mapsData)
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

        var tokens = try JSONDecoder().decode(OrderedDictionary<Dungeon.Key, Token>.self, from: tokensData)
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

        let json = try JSONDecoder().decode(DungeonJSON.self, from: dungeonData)
        source = .pending(json, maps, tokens)
    }

    func snapshot(contentType: UTType) throws -> Snapshot {
        #if false
        guard contentType == .dungeon else {
            preconditionFailure("snapshot(contentType:) called with unexpected \(contentType.identifier)")
        }

        let mapsFileWrapper = FileWrapper(directoryWithFileWrappers: [:])
        for map in dungeon.maps.values {
            map.fileWrapper.filename = mapsFileWrapper.addFileWrapper(map.fileWrapper)
        }

        let tokensFileWrapper = FileWrapper(directoryWithFileWrappers: [:])
        for token in dungeon.tokens.values {
            token.fileWrapper.filename = tokensFileWrapper.addFileWrapper(token.fileWrapper)
        }

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        return try Snapshot(
            dungeonData: encoder.encode(dungeon),
            mapsData: encoder.encode(dungeon.maps),
            mapsFileWrapper: mapsFileWrapper,
            tokensData: encoder.encode(dungeon.tokens),
            tokensFileWrapper: tokensFileWrapper
        )
        #endif
        return Snapshot()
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
        #if false
        FileWrapper(directoryWithFileWrappers: [
            Path.dungeon.rawValue: FileWrapper(regularFileWithContents: snapshot.dungeonData),
            Path.maps.rawValue: FileWrapper(regularFileWithContents: snapshot.mapsData),
            Path.mapsDir.rawValue: snapshot.mapsFileWrapper,
            Path.tokens.rawValue: FileWrapper(regularFileWithContents: snapshot.tokensData),
            Path.tokensDir.rawValue: snapshot.tokensFileWrapper,
        ])
        #endif
        return FileWrapper()
    }
}
