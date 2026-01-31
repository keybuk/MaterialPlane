//
//  EffectTool.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/14/26.
//

import FifthEdition
import OrderedCollections
import SpriteKit

/// Tool that creates effects.
class EffectTool: NSResponder {
    let scene: DungeonScene
    let effect: Effect

    private var mouseDownLocation: CGPoint = .zero
    private var effectNode: EffectNode?

    init(scene: DungeonScene, effect: Effect) {
        self.scene = scene
        self.effect = effect

        super.init()
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func mouseDown(with event: NSEvent) {
        mouseDownLocation = event.location(in: scene)
        if !event.modifierFlags.contains(.option) {
            mouseDownLocation = mouseDownLocation.snapTo(scene.dungeon.gridSize)
        }
        print("mouseDownLocation ← \(mouseDownLocation)")

        // TODO: Snap to intersection

        let effectNode = EffectNode(effect: effect)
        effectNode.position = mouseDownLocation
        effectNode.zPosition = DungeonScene.ZPosition.ui.rawValue
        scene.addChild(effectNode)

        effectNode.draw()
        self.effectNode = effectNode
    }

    override func mouseDragged(with event: NSEvent) {
        guard let effectNode else { return }

        // The total delta of movement in scenes coordinates, converted to the camera coordinates,
        // gives the size of the selection box.
        let mouseLocation = event.location(in: scene)
        let delta = mouseLocation - mouseDownLocation
        let distance = (delta.width * delta.width + delta.height * delta.height).squareRoot()
        let rotation = atan2(delta.height, delta.width)

        print("mouseLocation = \(mouseLocation)")
        print("delta = \(delta)")
        print("distance = \(distance)")
        print("rotation = \(rotation)")

        effectNode.size = distance.rounded(toMultipleOf: scene.dungeon.gridSize.width, rule: .towardZero)
        effectNode.zRotation = rotation

        print("size = \(effectNode.size)")

        if case .sphere = effect {
            print("sphere = \(effectNode.position), \(effectNode.size)")
            for (key, token) in scene.dungeon.tokens {
                guard let tokenNode = scene.childNode(withName: key.nodeName) as? TokenNode else { continue }

                let tokenRect = CGRect(origin: token.position, size: token.size)
                let center = tokenRect.mid
                let offset = center - effectNode.position
                let centerDistance = (offset.width * offset.width + offset.height * offset.height).squareRoot()

                print("\(token.creature!.name!) rect = \(tokenRect)")
                print("center = \(center)")
                print("offset = \(offset)")
                print("centerDIstance = \(centerDistance)")

                if centerDistance <= effectNode.size {
                    tokenNode.outlineNode?.color = effectNode.strokeColor
                    tokenNode.outlineNode?.isHidden = false
                } else {
                    tokenNode.outlineNode?.isHidden = true
                }
            }
        }

        effectNode.draw()
    }

    override func mouseUp(with _: NSEvent) {
        effectNode?.removeFromParent()
        effectNode = nil
    }

    override func mouseCancelled(with _: NSEvent) {
        effectNode?.removeFromParent()
        effectNode = nil
    }

    // first mouse position and time
    // movement -> box select
    // mouse up, moved/timer -> might be click
    //  - allow click on map
    //  - allow click on tokens
    // cmd- opt- etc. add/subtract by click or box
}
