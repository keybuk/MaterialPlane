//
//  CGRect+Insets.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/4/26.
//

import AppKit
import CoreGraphics

nonisolated extension CGRect {
    /// Insets a rect by the given edge insets.
    /// - Parameter insets: Edge insets.
    /// - Returns: A rect with each side inset by `insets`.
    ///
    /// Assumes a coordinate system where `(0, 0)` is the bottom-left.
    func insetBy(_ insets: NSEdgeInsets) -> Self {
        Self(x: origin.x + insets.left,
             y: origin.y + insets.bottom,
             width: size.width - insets.left - insets.right,
             height: size.height - insets.top - insets.bottom)
    }
}
