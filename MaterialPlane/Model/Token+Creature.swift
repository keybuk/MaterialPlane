//
//  Token+Creature.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/24/26.
//

import FifthEdition
import Foundation

extension Token {
    init(id: UUID = UUID(), creature: Creature) throws {
        guard let tokenPath = creature.tokenPath else {
            // FIXME: Don't crash here.
            fatalError("Can't create Token from Creature without tokenPath")
        }

        let url = URL.applicationSupportDirectory.appending(path: tokenPath, directoryHint: .notDirectory)
        let name = "\(id.uuidString).\(url.pathExtension)"

        let fileWrapper = try FileWrapper(url: url)
        fileWrapper.preferredFilename = name

        self.init(
            id: id,
            creature: creature,
            name: name,
            fileWrapper: fileWrapper,
        )
    }

    mutating func fixFileWrapper() throws {
        guard let tokenPath = creature?.tokenPath else {
            // FIXME: Don't crash here.
            fatalError("Can't create Token from Creature without tokenPath")
        }

        let url = URL.applicationSupportDirectory.appending(path: tokenPath, directoryHint: .notDirectory)
        name = "\(id.uuidString).\(url.pathExtension)"

        fileWrapper = try FileWrapper(url: url)
        fileWrapper!.preferredFilename = name
    }
}
