//
//  DungeonSceneViewDelegate.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/6/26.
//

import Foundation

/// Receives updates from DungeonSceneView.
protocol DungeonSceneViewDelegate {
    /// Informs the delegate that an editor command should be generated.
    mutating func shouldSendCommand(_ command: Editor.Command)

    /// Informs the delegate that the editor tool should be changed.
    mutating func shouldSetTool(_ tool: Editor.Tool)
}
