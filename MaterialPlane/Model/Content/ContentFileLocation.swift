//
//  ContentFileLocation.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

/// Where the files holding one kind of content are found in 5etools.
enum ContentFileLocation: Equatable, Hashable, Sendable {
    /// One file for each source, listed in an index, such as the bestiaries.
    case indexed(indexPath: String, basePath: String)

    /// One file for every source, such as the tables.
    case shared(path: String)
}
