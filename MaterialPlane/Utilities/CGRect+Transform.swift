//
//  CGRect+Transform.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/9/26.
//

import CoreGraphics

nonisolated extension CGRect {
    /// Apply a rotation transform to the rect.
    /// - Parameter angle: Angle of rotation.
    /// - Returns: Rotated rect.
    func rotated(by angle: CGFloat) -> Self {
        applying(
            CGAffineTransform
                .identity
                .translatedBy(x: midX, y: midY)
                .rotated(by: angle)
                .translatedBy(x: -midX, y: -midY),
        )
    }
}
