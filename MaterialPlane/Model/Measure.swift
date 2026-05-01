//
//  Measure.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 4/22/26.
//

import CoreGraphics

struct Measure {
    enum Endpoint {
        case point(CGPoint)
        case token(Dungeon.Key)
    }

    var position = Endpoint.point(.zero)
    var endpoint = Endpoint.point(.zero)
}

extension Measure {
    var frame: CGRect {
        guard case let .point(position) = position,
              case let .point(endpoint) = endpoint else { return .zero }

        // FIXME: how to implement when position/endpoint are tokens?
        // - Does it matter? This is only used when placing on paste/duplicate in which case they would be attached to
        // the tokens anyway.
        return CGRect(origin: position,
                      size: endpoint - position)
            .standardized
    }
}

extension Measure: Equatable {}
extension Measure.Endpoint: Equatable {}
