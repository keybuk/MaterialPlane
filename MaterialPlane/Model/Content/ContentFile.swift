//
//  ContentFile.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition

/// One kind of content, in the 5etools files of its container.
///
/// This is all that ``ContentLoader`` needs to know to load a kind of content, so adding a kind to the importer is a
/// constant in an extension and no new loading code. FifthEdition says where the files of the container are found. A
/// container that holds several kinds has one of these for each.
///
/// Content that may be a copy of other content has a ``CopyingContentFile`` instead.
struct ContentFile<File: ContentContainer & Decodable, Content: PublishedContent & Sendable>: Sendable {
    /// Content of a file.
    var contents: any KeyPath<File, [Content]> & Sendable
}
