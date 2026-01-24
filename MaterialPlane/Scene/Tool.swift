//
//  Tool.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/6/26.
//

import AppKit

/// Tools receive events from the scene and modify it accordingly.
protocol Tool {
    /// Informs the tool that the user pressed the left mouse button.
    mutating func mouseDown(in scene: DungeonScene, with event: NSEvent)

    /// Informs the tool that the user has moved the mouse with the left button pressed.
    mutating func mouseDragged(in scene: DungeonScene, with event: NSEvent)

    /// Informs the tool that the user has released the left mouse button.
    mutating func mouseUp(in scene: DungeonScene, with event: NSEvent)

    /// Informs the tool that the user has pressed or released a modifier key (Shift, Control, and so on).
    mutating func flagsChanged(in scene: DungeonScene, with event: NSEvent)

    /// Informs the tool that it should cancel any in-progress operation.
    mutating func cancel(in scene: DungeonScene)
}

extension Tool {
    func mouseDown(in _: DungeonScene, with _: NSEvent) {}
    func mouseDragged(in _: DungeonScene, with _: NSEvent) {}
    func mouseUp(in _: DungeonScene, with _: NSEvent) {}

    func flagsChanged(in _: DungeonScene, with _: NSEvent) {}

    func cancel(in _: DungeonScene) {}
}

enum ToolSelection: Hashable {
    case select
    case hand
    case grid
    case measure
    case effect(_ effect: Effect)
    case room

    func tool() -> (any Tool)? {
        switch self {
        case .select: SelectTool()
        case .hand: HandTool()
        case .grid: GridTool()
        case let .effect(effect): EffectTool(effect: effect)
        default: nil
        }
    }
}
