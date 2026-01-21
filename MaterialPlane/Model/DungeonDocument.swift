//
//  DungeonDocument.swift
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
        case camera = "Camera.json"
        case assets = "Assets.json"
        case maps = "Maps.json"
        case tokens = "Tokens.json"
        case assetsDir = "Assets"
    }

    struct Snapshot {
        let dungeonData: Data
        let cameraData: Data
        let assetsData: Data
        let mapsData: Data
        let tokensData: Data
        let assetFiles: [String: Data]
    }

    @Published var dungeon: Dungeon

    /// Camera position, scale, and rotation.
    ///
    /// This represents the camera for the Dungeon Master.
    @Published var camera = Camera()

    init() {
        dungeon = Dungeon()
    }

    init(configuration: ReadConfiguration) throws {
        guard let fileWrappers = configuration.file.fileWrappers,
              let dungeonData = fileWrappers[Path.dungeon.rawValue]?.regularFileContents
        else {
            throw CocoaError(.fileReadCorruptFile)
        }
        dungeon = try JSONDecoder().decode(Dungeon.self, from: dungeonData)

        guard let cameraData = fileWrappers[Path.camera.rawValue]?.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        camera = try JSONDecoder().decode(Camera.self, from: cameraData)

        guard let assetsData = fileWrappers[Path.assets.rawValue]?.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let assets = try JSONDecoder().decode([Asset].self, from: assetsData)

        guard let assetFiles = fileWrappers[Path.assetsDir.rawValue] else {
            throw CocoaError(.fileReadCorruptFile)
        }
        for var asset in assets {
            guard let assetFileWrapper = assetFiles.fileWrappers?[asset.path] else {
                throw CocoaError(.fileReadCorruptFile)
            }

            asset.fileWrapper = assetFileWrapper
            dungeon.assets[asset.id] = asset
        }

        guard let mapsData = fileWrappers[Path.maps.rawValue]?.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        dungeon.maps = try .init(uniqueKeysWithValues: JSONDecoder().decode([Map].self, from: mapsData).map {
            ($0.id, $0)
        })

        guard let tokensData = fileWrappers[Path.tokens.rawValue]?.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        dungeon.tokens = try .init(uniqueKeysWithValues: JSONDecoder().decode([Token].self, from: tokensData).map {
            ($0.id, $0)
        })
    }

    func snapshot(contentType _: UTType) throws -> Snapshot {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        return try Snapshot(
            dungeonData: encoder.encode(dungeon),
            cameraData: encoder.encode(camera),
            assetsData: encoder.encode(dungeon.assets.map { $1 }),
            mapsData: encoder.encode(dungeon.maps.map { $1 }),
            tokensData: encoder.encode(dungeon.tokens.map { $1 }),
            assetFiles: .init(uniqueKeysWithValues: dungeon.assets.map {
                ($1.path, $1.data!)
            }),
        )
    }

    func fileWrapper(snapshot: Snapshot, configuration _: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(directoryWithFileWrappers: [
            Path.dungeon.rawValue: FileWrapper(regularFileWithContents: snapshot.dungeonData),
            Path.camera.rawValue: FileWrapper(regularFileWithContents: snapshot.cameraData),
            Path.assets.rawValue: FileWrapper(regularFileWithContents: snapshot.assetsData),
            Path.maps.rawValue: FileWrapper(regularFileWithContents: snapshot.mapsData),
            Path.tokens.rawValue: FileWrapper(regularFileWithContents: snapshot.tokensData),
            Path.assetsDir.rawValue: FileWrapper(directoryWithFileWrappers: snapshot.assetFiles.mapValues {
                FileWrapper(regularFileWithContents: $0)
            }),
        ])
    }
}
