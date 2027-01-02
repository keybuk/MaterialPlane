//
//  Effect.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/18/26.
//

import Foundation

/// Shape of an area of effect.
enum Effect {
    /// Cone spreading from a point of origin.
    case cone

    /// Cube with a point of origin on one face.
    case cube

    /// Cylinder centered on a point of origin on its base.
    case cylinder

    /// Emanation extending from a creature in every direction.
    case emanation

    /// Line extending from a point of origin.
    case line

    /// Line of sight from one point to another.
    case lineOfSight

    /// Sphere extending from a point of origin at its center.
    case sphere
}
