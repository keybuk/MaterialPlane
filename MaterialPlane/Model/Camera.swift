//
//  Camera.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/19/26.
//

import CoreGraphics

/// Camera position within the Dungeon.
struct Camera {
    /// Position of the camera in scene coordinates.
    var position = CGPoint.zero {
        didSet {
            pendingPosition = nil
        }
    }

    /// Scaling factor from camera coordinates to scene coordinates.
    var scale = CGSize.zero {
        didSet {
            pendingScale = nil
        }
    }

    /// Rotation of the camera about the z axis (in radians).
    var zRotation: CGFloat = 0 {
        didSet {
            pendingZRotation = nil
        }
    }

    /// Position to be set when the scene is updated.
    var pendingPosition: CGPoint?

    /// Scaling factor to be set when the scene is updated.
    var pendingScale: CGSize?

    /// Rotation to be set when the cene is updated.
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

nonisolated extension Camera: Equatable {
    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.position == rhs.position
            && lhs.scale == rhs.scale
            && lhs.zRotation == rhs.zRotation
    }
}

nonisolated extension Camera: Hashable {
    func hash(into hasher: inout Hasher) {
        position.hash(into: &hasher)
        scale.hash(into: &hasher)
        zRotation.hash(into: &hasher)
    }
}

extension Camera {
    /// Tolerance used for Camera values.
    ///
    /// When we set SKCameraNode.some kind of internal rounding or math takes place, meaning we don't get
    /// back the exact values we set; so we use this tolerance to work around that.
    private static let tolerance = 0.001

    /// Factor to change the camera scale when zooming in and out.
    static let zoomScaleFactor = CGSize.square(0.75)

    /// Angle to rotate the camera by.
    static let rotationAngle = CGFloat.pi / 4

    /// Whether the view scale matches the display size.
    var isActualSize: Bool {
        get {
            (pendingScale ?? scale)
                .isAlmostEqual(to: actualSizeScale,
                               tolerance: Camera.tolerance)
        }
        mutating set {
            pendingScale = actualSizeScale
        }
    }

    /// Whether the view is fitted to the content.
    var isFitted: Bool {
        get {
            (pendingScale ?? scale).isAlmostEqual(to: fittedScale,
                                                  tolerance: Camera.tolerance)
                && (pendingPosition ?? position).isAlmostEqual(to: fittedPosition,
                                                               tolerance: Camera.tolerance)
        }
        mutating set {
            pendingScale = fittedScale
            pendingPosition = fittedPosition
        }
    }

    /// Whether the view is fitted to the selection.
    var isSelected: Bool {
        get {
            (pendingScale ?? scale).isAlmostEqual(to: selectedScale,
                                                  tolerance: Camera.tolerance)
                && (pendingPosition ?? position).isAlmostEqual(to: selectedPosition,
                                                               tolerance: Camera.tolerance)
        }
        mutating set {
            pendingScale = selectedScale
            pendingPosition = selectedPosition
        }
    }

    /// Increase the scaling factor by the default ratio.
    mutating func zoomIn() {
        pendingScale = (pendingScale ?? scale) * Camera.zoomScaleFactor
    }

    /// Decrease the scaling factor by the default ratio.
    mutating func zoomOut() {
        pendingScale = (pendingScale ?? scale) / Camera.zoomScaleFactor
    }

    /// Rotate the camera by the default angle.
    mutating func rotateLeft() {
        pendingZRotation = (pendingZRotation ?? zRotation) - Camera.rotationAngle
    }

    /// Rotate the camera by the inverse of the default angle.
    mutating func rotateRight() {
        pendingZRotation = (pendingZRotation ?? zRotation) + Camera.rotationAngle
    }
}
