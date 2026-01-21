//
//  DungeonSceneDelegate.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/6/26.
//

import Foundation

/// Receives updates from DungeonScene.
protocol DungeonSceneDelegate {
    /// Informs the delegate that the camera changed.
    mutating func cameraDidChange(position: CGPoint, scale: CGSize, zRotation: CGFloat)

    /// Informs the delegate that the view parameters changed.
    mutating func viewDidChange(fittedPosition: CGPoint, fittedScale: CGSize, actualSizeScale: CGSize)
}
