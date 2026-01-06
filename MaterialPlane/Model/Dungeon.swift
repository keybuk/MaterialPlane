//
//  Dungeon.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/18/25.
//

import CoreGraphics
import FifthEdition
import Foundation
import UniformTypeIdentifiers

@Observable
class Dungeon {
    typealias ID = UUID
    var id: ID

    private static var dungeons: [UUID: Dungeon] = [:]

    init(id: UUID = UUID()) {
        self.id = id
        Self.dungeons[self.id] = self
    }

    static func from(id: UUID) -> Dungeon {
        guard let dungeon = dungeons[id] else {
            // FIXME: This happens because of state restoration, and is where we'd load the Dungeon again.
            print("Dungeon \(id) came from different world")
            return Dungeon(id: id)
        }

        return dungeon
    }

    var maps: [Map] = []
    var tokens: [Token] = []
}

@Observable
class Asset {
    typealias ID = UUID
    var id: ID

    var name: String
    var data: Data
    var contentType: UTType

    init(id: UUID = UUID(), name: String, contentType: UTType, data: Data) {
        self.id = id
        self.name = name
        self.contentType = contentType
        self.data = data
    }
}

@Observable
class Map: Asset {
    var position: CGPoint
    var anchorPoint: CGPoint = .center
    var scale: CGSize = .square(1)

    init(from url: URL, at point: CGPoint = .zero) throws {
        position = point

        guard url.startAccessingSecurityScopedResource() else {
            // FIXME: Don't crash here
            fatalError("Can't access the asset")
        }
        defer { url.stopAccessingSecurityScopedResource() }

        guard let urlContentType = try url.resourceValues(forKeys: [.contentTypeKey]).contentType else {
            fatalError("Couldn't get content type")
        }

        try super.init(name: url.lastPathComponent,
                       contentType: urlContentType,
                       data: Data(contentsOf: url))
    }
}

@Observable
class Token: Asset {
    var creature: Creature
    var position: CGPoint

    init(from creature: Creature, at point: CGPoint) throws {
        self.creature = creature
        position = point

        let url = URL.applicationSupportDirectory.appending(path: creature.tokenPath!)

        guard let urlContentType = try url.resourceValues(forKeys: [.contentTypeKey]).contentType else {
            fatalError("Couldn't get content type")
        }

        try super.init(name: url.lastPathComponent,
                       contentType: urlContentType,
                       data: Data(contentsOf: url))
    }
}
