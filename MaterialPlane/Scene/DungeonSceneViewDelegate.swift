//
//  DungeonSceneViewDelegate.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/6/26.
//

import Foundation

/// Receives updates from DungeonSceneView.
protocol DungeonSceneViewDelegate {
    /// Informs the delegate that the editor should be changed.
    mutating func setEditor(tool: Editor.Tool?, effect: Effect?)
}
