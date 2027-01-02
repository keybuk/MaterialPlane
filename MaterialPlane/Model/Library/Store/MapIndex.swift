//
//  MapIndex.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/29/26.
//

import FifthEdition
import Foundation
import SwiftData

/// One map from the text of a book or an adventure, imported with its source.
///
/// The text itself isn't stored, only the images in it that are maps. The file of a map isn't either: ``image`` says
/// where it is, for when the map is first looked at or added to a dungeon.
@Model
final class MapIndex {
    /// Identifier of the book or adventure the map is in.
    var corpusIdentifier: String

    /// Index of the chapter the map is in, in the contents of its book or adventure.
    var chapter: Int

    /// Identifier of the map within its book or adventure, or `nil` when it has none.
    var identifier: String?

    /// Title of the map, which may contain inline markup, or `nil` when it has none.
    var title: String?

    /// Width of the image, in pixels.
    var width: Int?

    /// Height of the image, in pixels.
    var height: Int?

    /// Whether the map is the one to show to players, rather than the one for the Dungeon Master.
    var isPlayerVersion: Bool

    /// Identifier of the map this one is another version of, or `nil` when it stands alone.
    ///
    /// The players' version of a map names the Dungeon Master's version of it. So does any other version, such as one
    /// without tokens or labels.
    var parentIdentifier: String?

    /// Image of the map, with its grid, encoded as JSON.
    var data: Data

    /// Source the map was imported with.
    @Relationship(inverse: \SourceIndex.mapIndexes)
    var sourceIndex: SourceIndex?

    /// Create an index for a map.
    /// - Parameters:
    ///   - image: Image of the map, from the text of a book or an adventure.
    ///   - chapter: Index of the chapter the image is in.
    ///   - corpusIdentifier: Identifier of the book or adventure.
    /// - Throws: `EncodingError` when the image can't be encoded.
    init(_ image: Entry.Image, chapter: Int, corpusIdentifier: String) throws {
        self.corpusIdentifier = corpusIdentifier
        self.chapter = chapter
        identifier = image.id
        title = image.title
        width = image.width
        height = image.height
        isPlayerVersion = image.imageType == .mapPlayer
        parentIdentifier = image.mapParent?.id
        data = try JSONEncoder().encode(image)
    }
}

extension MapIndex {
    /// Image of the map, which says where its file is and gives its grid.
    /// - Throws: `DecodingError` when the image was encoded in an older format.
    @Transient
    var image: Entry.Image {
        get throws {
            try JSONDecoder().decode(Entry.Image.self, from: data)
        }
    }
}
