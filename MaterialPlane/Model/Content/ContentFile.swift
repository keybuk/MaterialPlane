//
//  ContentFile.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition

/// One kind of content, and the 5etools files that hold it.
///
/// This is all that ``ContentLoader`` needs to know to load a kind of content, so adding a kind to the importer is a
/// constant in an extension and no new loading code. A file that holds several kinds has one of these for each.
///
/// Content that may be a copy of other content has a ``CopyingContentFile`` instead.
struct ContentFile<File: Decodable & Sendable, Content: PublishedContent & Sendable>: Sendable {
    /// Kind of content.
    var entity: Entity

    /// Where the files are found.
    var location: ContentFileLocation

    /// Content of a file.
    var contents: any KeyPath<File, [Content]> & Sendable
}
