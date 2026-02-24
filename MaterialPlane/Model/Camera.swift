//
//  Camera.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/19/26.
//

import CoreGraphics

/// Camera position within the Dungeon.
struct Camera {
    var position = CGPoint.zero
    var scale = CGSize.zero
    var zRotation: CGFloat = 0

    var pendingPosition: CGPoint?
    var pendingScale: CGSize?
    var pendingZRotation: CGFloat?

    /// Camera position when ``isFitted``.
    var fittedPosition = CGPoint.zero

    /// Camera scale when ``isFitted``.
    var fittedScale = CGSize.zero

    /// Camera position when ``isSelected``.
    var selectedPosition = CGPoint.zero

    /// Camera scale when ``isSelected``.
    var selectedScale = CGSize.zero

    /// Camera scale when ``isActualSize``.
    var actualSizeScale = CGSize.square(1)
}

extension Camera: Equatable {}
extension Camera: Hashable {}

extension Camera {
    /// Factor to change the camera scale when zooming in and out.
    static let zoomScaleFactor = CGSize.square(0.75)

    /// Angle to rotate the camera by.
    static let rotationAngle = CGFloat.pi / 4

    /// Whether the view scale matches the display size.
    var isActualSize: Bool {
        get { scale.isAlmostEqual(to: actualSizeScale, tolerance: 0.01) }
        mutating set {
            pendingScale = actualSizeScale
        }
    }

    /// Whether the view is fitted to the content.
    var isFitted: Bool {
        get {
            scale.isAlmostEqual(to: fittedScale, tolerance: 0.01)
                && position.isAlmostEqual(to: fittedPosition, tolerance: 0.01)
        }
        mutating set {
            pendingScale = fittedScale
            pendingPosition = fittedPosition
        }
    }

    /// Whether the view is fitted to the selection.
    var isSelected: Bool {
        get {
            scale.isAlmostEqual(to: selectedScale, tolerance: 0.01)
                && position.isAlmostEqual(to: selectedPosition, tolerance: 0.01)
        }
        mutating set {
            pendingScale = selectedScale
            pendingPosition = selectedPosition
        }
    }

    mutating func zoomIn() {
        pendingScale = scale * Camera.zoomScaleFactor
    }

    mutating func zoomOut() {
        pendingScale = scale / Camera.zoomScaleFactor
    }

    mutating func rotateLeft() {
        pendingZRotation = zRotation - Camera.rotationAngle
    }

    mutating func rotateRight() {
        pendingZRotation = zRotation + Camera.rotationAngle
    }
}
