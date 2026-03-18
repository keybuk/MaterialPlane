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

final class DungeonDocument: ReferenceFileDocument {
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
        let mapsFiles: [String: FileWrapper]
        let tokensData: Data
        let tokensFiles: [String: FileWrapper]
    }

    @Published var dungeon: Dungeon

    init() {
        dungeon = Dungeon()
    }

    init(configuration: ReadConfiguration) throws {
        guard let fileWrappers = configuration.file.fileWrappers else {
            throw CocoaError(.fileReadCorruptFile)
        }

        // Parse top-level data.
        guard let dungeonData = fileWrappers[Path.dungeon.rawValue]?.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        dungeon = try JSONDecoder().decode(Dungeon.self, from: dungeonData)

        // Maps.
        guard let mapsData = fileWrappers[Path.maps.rawValue]?.regularFileContents,
              let mapsFileWrappers = fileWrappers[Path.mapsDir.rawValue]?.fileWrappers
        else {
            throw CocoaError(.fileReadCorruptFile)
        }
        for var map in try JSONDecoder().decode([Map].self, from: mapsData) {
            guard let mapFile = mapsFileWrappers[map.name] else {
                throw CocoaError(.fileReadCorruptFile)
            }

            map.fileWrapper = mapFile
            dungeon.maps[map.id] = map
        }

        // Tokens.
        guard let tokensData = fileWrappers[Path.tokens.rawValue]?.regularFileContents,
              let tokensFileWrappers = fileWrappers[Path.tokensDir.rawValue]?.fileWrappers
        else {
            throw CocoaError(.fileReadCorruptFile)
        }
        for var token in try JSONDecoder().decode([Token].self, from: tokensData) {
            guard let tokenFile = tokensFileWrappers[token.name] else {
                throw CocoaError(.fileReadCorruptFile)
            }

            token.fileWrapper = tokenFile
            dungeon.tokens[token.id] = token
        }
    }

    func snapshot(contentType _: UTType) throws -> Snapshot {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        return try Snapshot(
            dungeonData: encoder.encode(dungeon),
            mapsData: encoder.encode([Map](dungeon.maps.values)),
            mapsFiles: .init(uniqueKeysWithValues: dungeon.maps.values.map { ($0.name, $0.fileWrapper!) }),
            tokensData: encoder.encode([Token](dungeon.tokens.values)),
            tokensFiles: .init(uniqueKeysWithValues: dungeon.tokens.values.map { ($0.name, $0.fileWrapper!) }),
        )
    }

    func fileWrapper(snapshot: Snapshot, configuration _: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(directoryWithFileWrappers: [
            Path.dungeon.rawValue: FileWrapper(regularFileWithContents: snapshot.dungeonData),
            Path.maps.rawValue: FileWrapper(regularFileWithContents: snapshot.mapsData),
            Path.mapsDir.rawValue: FileWrapper(directoryWithFileWrappers: snapshot.mapsFiles),
            Path.tokens.rawValue: FileWrapper(regularFileWithContents: snapshot.tokensData),
            Path.tokensDir.rawValue: FileWrapper(directoryWithFileWrappers: snapshot.tokensFiles),
        ])
    }
}
