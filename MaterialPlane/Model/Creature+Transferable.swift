//
//  Creature+Transferable.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/7/26.
//

public import CoreTransferable
import FifthEdition

extension Creature: @retroactive Transferable {
    public static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: .creature)
    }
}
