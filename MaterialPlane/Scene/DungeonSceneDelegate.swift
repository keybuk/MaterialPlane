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
    /// - Parameters:
    ///   - isActualSize: `true` if the camera scale is equivalent to the actual size.
    ///   - isFitted: `true` if the camera scale and position fits the scene.
    mutating func didChangeCamera(isActualSize: Bool, isFitted: Bool)
}
