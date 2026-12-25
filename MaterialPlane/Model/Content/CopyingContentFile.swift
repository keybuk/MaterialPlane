//
//  CopyingContentFile.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition
import Foundation

/// One kind of content that may be a copy of other content, and the 5etools files that hold it.
///
/// A copy takes what it leaves out from its parent, which may be in the file of another source, so these files are
/// loaded by ``ContentLoader/load(_:sources:templates:parents:progress:)``, which finds the parents. Loading them as
/// a ``ContentFile`` would leave the copies out without saying so, which is why they have a type of their own.
struct CopyingContentFile<File, Content>: Sendable
    where File: DecodableWithConfiguration & Sendable,
    File.DecodingConfiguration == CopyDecodingConfiguration<Content>,
    Content: CopyableContent & PublishedContent & Sendable
{
    /// Kind of content.
    var entity: Entity

    /// Where the files are found.
    var location: ContentFileLocation

    /// Content of a file.
    var contents: any KeyPath<File, [Content]> & Sendable
}
