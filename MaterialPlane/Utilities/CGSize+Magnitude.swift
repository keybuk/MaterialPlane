//
//  CGSize+Magnitude.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/4/26.
//

import CoreGraphics

nonisolated extension CGSize {
    /// Returns the smaller of the width or height of the size.
    var min: CGFloat {
        Swift.min(width, height)
    }

    /// Returns the larger of the width or height of the size.
    var max: CGFloat {
        Swift.max(width, height)
    }

    /// Returns the smaller magnitude of the width or height of the size.
    var minMagnitude: CGFloat {
        Swift.min(abs(width), abs(height))
    }

    /// Returns the larger magnitude of the width or height of the size.
    var maxMagnitude: CGFloat {
        Swift.max(abs(width), abs(height))
    }
}

/// Returns the absolute value of the given size.
/// - Parameter size: A size.
/// - Returns: The absolute value of `size`.
nonisolated func abs(_ size: CGSize) -> CGSize {
    CGSize(width: abs(size.width), height: abs(size.height))
}
