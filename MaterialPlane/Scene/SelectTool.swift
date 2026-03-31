//
//  SelectTool.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/14/26.
//

import OrderedCollections
import SpriteKit

/// Tool that selects things in the scene.
///
/// Selection is the default editing tool when no other tool is selected, either selecting tokens by creating a
/// ``SelectNode``, or performing operations on a selection within the scene's ``SelectionNode``.
class SelectTool: NSResponder {
    let scene: DungeonScene

    /// Select node while selecting tokens.
    private var selectNode: SelectNode?

    init(scene: DungeonScene) {
        self.scene = scene

        super.init()
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        preconditionFailure("init(coder:) has not been implemented")
    }

    override func mouseDown(with event: NSEvent) {
        let mouseDownLocation = event.location(in: scene)
        let selectionNode = scene.node(at: mouseDownLocation, withType: SelectionNode.self)
        let tokenNode = scene.node(at: mouseDownLocation, withType: TokenNode.self)
        let operation = SelectNode.Operation(modifierFlags: event.keyModifierFlags)

        if operation == .replace, let selectionNode {
            // Mouse down within selection.
            selectionNode.mouseDown(with: event)
        } else if operation == .replace, let tokenNode {
            // Mouse down on token outside selection selects the token and then continues as selected.
            scene.dungeon.select([tokenNode.key])

            let selectionNode = scene.updateSelectionNode(selectedFrame: tokenNode.calculateAccumulatedFrame())
            selectionNode?.mouseDown(with: event)
        } else {
            // Otherwise begin a selection box.
            selectNode = SelectNode(location: mouseDownLocation, operation: operation)
            scene.cameraNode.addChild(selectNode!)
        }
    }

    override func mouseDragged(with event: NSEvent) {
        if let selectNode {
            selectNode.mouseDragged(with: event)
        } else if let selectionNode = scene.cameraNode.childNode(withType: SelectionNode.self) {
            selectionNode.mouseDragged(with: event)
        }
    }

    override func mouseUp(with event: NSEvent) {
        if let selectNode {
            selectNode.mouseUp(with: event)
            selectNode.removeFromParent()
            self.selectNode = nil
        } else if let selectionNode = scene.cameraNode.childNode(withType: SelectionNode.self) {
            selectionNode.mouseUp(with: event)
        }
    }

    override func mouseCancelled(with event: NSEvent) {
        if let selectNode {
            selectNode.mouseCancelled(with: event)
            selectNode.removeFromParent()
            self.selectNode = nil
        } else if let selectionNode = scene.cameraNode.childNode(withType: SelectionNode.self) {
            selectionNode.mouseCancelled(with: event)
        }
    }

    override func flagsChanged(with event: NSEvent) {
        if let selectNode {
            selectNode.flagsChanged(with: event)
        } else if let selectionNode = scene.cameraNode.childNode(withType: SelectionNode.self) {
            selectionNode.flagsChanged(with: event)
        }
    }

    override func keyDown(with event: NSEvent) {
        if let selectNode {
            selectNode.keyDown(with: event)
        } else if let selectionNode = scene.cameraNode.childNode(withType: SelectionNode.self) {
            selectionNode.keyDown(with: event)
        }
    }
}
