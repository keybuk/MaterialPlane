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

extension Dungeon: ReferenceFileDocument {
    static let readableContentTypes: [UTType] = [.dungeon]

    enum Path: String {
        case dungeon = "Dungeon.json"
        case maps = "Maps.json"
        case mapsDir = "Maps"
        case tokens = "Tokens.json"
        case tokensDir = "Tokens"
    }

    struct Snapshot {
        let dungeonData: Data
        let mapsData: Data
        let mapsFileWrapper: FileWrapper
        let tokensData: Data
        let tokensFileWrapper: FileWrapper
    }

    convenience init(configuration: ReadConfiguration) throws {
        guard let fileWrappers = configuration.file.fileWrappers else {
            throw CocoaError(.fileReadCorruptFile)
        }

        // Parse top-level data.
        guard let dungeonData = fileWrappers[Path.dungeon.rawValue]?.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        try self.init(from: dungeonData)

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

    func snapshot(contentType _: UTType) throws -> Snapshot {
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
            dungeonData: encoder.encode(self),
            mapsData: encoder.encode(maps),
            mapsFileWrapper: mapsFileWrapper,
            tokensData: encoder.encode(tokens),
            tokensFileWrapper: tokensFileWrapper,
        )
    }

    func fileWrapper(snapshot: Snapshot, configuration _: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(directoryWithFileWrappers: [
            Path.dungeon.rawValue: FileWrapper(regularFileWithContents: snapshot.dungeonData),
            Path.maps.rawValue: FileWrapper(regularFileWithContents: snapshot.mapsData),
            Path.mapsDir.rawValue: snapshot.mapsFileWrapper,
            Path.tokens.rawValue: FileWrapper(regularFileWithContents: snapshot.tokensData),
            Path.tokensDir.rawValue: snapshot.tokensFileWrapper,
        ])
    }
}
