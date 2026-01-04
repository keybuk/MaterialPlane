//
//  CGPoint+CGPoint.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/4/26.
//

import Foundation

extension CGPoint {
    static prefix func - (point: CGPoint) -> CGPoint {
        CGPoint(x: -point.x, y: -point.y)
    }
}
