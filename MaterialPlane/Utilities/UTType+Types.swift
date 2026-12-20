//
//  UTType+Types.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/11/26.
//

import UniformTypeIdentifiers

extension UTType {
    /// Type of a 5etools creature.
    static let creature = UTType(exportedAs: "5e.tools.creature")

    /// Type of a Material Plane dungeon package.
    static let dungeon = UTType(exportedAs: "com.netsplit.MaterialPlane.Dungeon")

    /// Type of a Material Plane token.
    static let token = UTType(exportedAs: "com.netsplit.MaterialPlane.Token")

    /// Type of a Material Plane token image.
    static let tokenImage = UTType(exportedAs: "com.netsplit.MaterialPlane.Token.Image")
}
