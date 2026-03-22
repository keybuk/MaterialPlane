//
//  Creature+Transferable.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/7/26.
//

import FifthEdition
import SwiftUI

nonisolated extension Creature: @retroactive Transferable {
    public static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: .creature)
    }
}
