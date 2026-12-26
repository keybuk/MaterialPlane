//
//  CopyingContentFile.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition
import Foundation

/// One kind of content that may be a copy of other content, in the 5etools files of its container.
///
/// A copy takes what it leaves out from its parent, which may be in the file of another source, so these files are
/// loaded by ``ContentLoader/load(_:sources:templates:parents:progress:)``, which finds the parents. Loading them as
/// a ``ContentFile`` would leave the copies out without saying so, which is why they have a type of their own.
struct CopyingContentFile<File, Content>: Sendable
    where File: ContentContainer & DecodableWithConfiguration,
    File.DecodingConfiguration == CopyDecodingConfiguration<Content>,
    Content: CopyableContent & PublishedContent & Sendable
{
    /// Content of a file.
    var contents: any KeyPath<File, [Content]> & Sendable
}
