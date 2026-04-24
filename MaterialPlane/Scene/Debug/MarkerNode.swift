//
//  MarkerNode.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/9/26.
//

#if DEBUG
import SpriteKit

final class MarkerNode: SKShapeNode {
    init(_ color: NSColor = .white) {
        super.init()

        isAntialiased = false
        lineWidth = 4
        strokeColor = color
        zPosition = DungeonScene.ZPosition.debug.rawValue

        let path = CGMutablePath()
        path.move(to: CGPoint(x: -10, y: -10))
        path.addLine(to: CGPoint(x: 10, y: -10))
        path.addLine(to: CGPoint(x: 10, y: 10))
        path.addLine(to: CGPoint(x: -10, y: 10))
        path.addLine(to: CGPoint(x: -10, y: -10))

        path.move(to: CGPoint(x: 0, y: -10))
        path.addLine(to: CGPoint(x: 0, y: -20))

        path.move(to: CGPoint(x: 0, y: 10))
        path.addLine(to: CGPoint(x: 0, y: 20))

        path.move(to: CGPoint(x: -10, y: 0))
        path.addLine(to: CGPoint(x: -20, y: 0))

        path.move(to: CGPoint(x: 10, y: 0))
        path.addLine(to: CGPoint(x: 20, y: 0))

        self.path = path
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        preconditionFailure("init(coder:) has not been implemented")
    }

    override var description: String {
        "<\(String(reflecting: type(of: self)))>"
            + super.description.trimmingPrefix("<SKShapeNode>")
    }
}
#endif
