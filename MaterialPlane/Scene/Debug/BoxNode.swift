//
//  BoxNode.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/12/26.
//

#if DEBUG
import SpriteKit

class BoxNode: SKShapeNode, RedrawableNode {
    var size = CGSize.zero {
        didSet { draw() }
    }

    var anchorPoint = CGPoint.center {
        didSet { draw() }
    }

    init(_ color: NSColor = .white) {
        super.init()

        isAntialiased = false
        lineWidth = 4
        strokeColor = color
        zPosition = DungeonScene.ZPosition.debug.rawValue
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        preconditionFailure("init(coder:) has not been implemented")
    }

    override var description: String {
        "<\(String(reflecting: type(of: self)))>"
            + super.description.trimmingPrefix("<SKShapeNode>")
    }

    func draw() {
        let bounds = CGRect(bounds: size, anchorPoint: anchorPoint)

        let path = CGMutablePath()
        path.move(to: CGPoint(x: bounds.minX, y: bounds.minY))
        path.addLine(to: CGPoint(x: bounds.maxX, y: bounds.minY))
        path.addLine(to: CGPoint(x: bounds.maxX, y: bounds.maxY))
        path.addLine(to: CGPoint(x: bounds.minX, y: bounds.maxY))
        path.addLine(to: CGPoint(x: bounds.minX, y: bounds.minY))
        self.path = path
    }
}
#endif
