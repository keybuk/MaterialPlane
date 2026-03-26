//
//  Camera.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/19/26.
//

import CoreGraphics
import SwiftUI

/// Camera position within the Dungeon.
///
/// `Camera` is a `Dungeon` property that is updated based on the SpriteKit camera and scene, and observed by SwiftUI.
/// Since setting these properties does not directly change the SpriteKit camera, `DungeonView` uses the
/// ``pendingPosition``, ``pendingScale``, and ``pendingRotation`` properties to determine if the camera needs to be
/// changed.
struct Camera {
    /// Position of the camera in scene coordinates.
    var position = CGPoint.zero {
        didSet {
            pendingPosition = nil
        }
    }

    /// Scaling factor from camera coordinates to scene coordinates.
    var scale = CGSize.square(1) {
        didSet {
            pendingScale = nil
        }
    }

    /// Rotation of the camera about the z axis (in radians).
    var rotation: CGFloat = 0 {
        didSet {
            pendingRotation = nil
        }
    }

    /// Position to be set when the scene is updated.
    var pendingPosition: CGPoint?

    /// Scaling factor to be set when the scene is updated.
    var pendingScale: CGSize?

    /// Rotation to be set when the scene is updated.
    var pendingRotation: CGFloat?

    /// Size of scene visible.
    var size = CGSize.zero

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

    #if DEBUG
    private static let exclusiveRenderOptions: Set<DebugOptions> = [
        .showVision,
        .showFogOfWar,
        .showShaderInput,
        .renderFogOfWar,
        .renderDimLight,
        .renderBrightLight,
        .renderVision,
    ]

    /// Debug options.
    var debugOptions: Set<DebugOptions> = [] {
        didSet {
            let added = debugOptions.subtracting(oldValue)
            if let exclusive = added.intersection(Camera.exclusiveRenderOptions).first {
                debugOptions.subtract(Camera.exclusiveRenderOptions)
                debugOptions.insert(exclusive)
            }
        }
    }
    #endif
}

extension Camera: Equatable {}

extension Camera {
    /// Tolerance used for Camera values.
    ///
    /// When we set SKCameraNode.some kind of internal rounding or math takes place, meaning we don't get
    /// back the exact values we set; so we use this tolerance to work around that.
    static let tolerance = 0.001

    /// Factor to change the camera scale when zooming in and out.
    static let zoomScaleFactor = CGSize.square(0.75)

    /// Angle to rotate the camera by.
    static let rotationAngle = CGFloat.pi / 4

    /// Frame of visible scene.
    var frame: CGRect {
        CGRect(origin: position, bounds: size)
            .rotated(by: rotation)
    }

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
        pendingRotation = (pendingRotation ?? rotation) - Camera.rotationAngle
    }

    /// Rotate the camera by the inverse of the default angle.
    mutating func rotateRight() {
        pendingRotation = (pendingRotation ?? rotation) + Camera.rotationAngle
    }
}

extension FocusedValues {
    @Entry var camera: Binding<Camera>?
}
