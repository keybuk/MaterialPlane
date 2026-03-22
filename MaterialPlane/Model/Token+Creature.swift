//
//  Token+Creature.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/24/26.
//

import FifthEdition
import Foundation

extension Token {
    init(creature: Creature) throws {
        guard let tokenPath = creature.tokenPath else {
            // FIXME: Don't crash here.
            fatalError("Can't create Token from Creature without tokenPath")
        }

        let url = URL.applicationSupportDirectory.appending(path: tokenPath, directoryHint: .notDirectory)
        let name = "\(UUID().uuidString).\(url.pathExtension)"

        let fileWrapper = try FileWrapper(url: url)
        fileWrapper.preferredFilename = name

        self.init(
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
        name = "\(UUID().uuidString).\(url.pathExtension)"

        fileWrapper = try FileWrapper(url: url)
        fileWrapper!.preferredFilename = name
    }
}
