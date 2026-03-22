//
//  UTType+Types.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/11/26.
//

import UniformTypeIdentifiers

nonisolated extension UTType {
    static let creature = UTType(exportedAs: "5e.tools.creature")

    static let dungeon = UTType(exportedAs: "\(Bundle.main.bundleIdentifier!).Dungeon")
    static let token = UTType(exportedAs: "\(Bundle.main.bundleIdentifier!).Token")
    static let tokenImage = UTType(exportedAs: "\(Bundle.main.bundleIdentifier!).Token.Image")
}
