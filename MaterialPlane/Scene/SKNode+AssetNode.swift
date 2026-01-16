//
//  SKNode+AssetNode.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/4/26.
//

import SpriteKit

protocol AssetNode: SKNode {
    var size: CGSize { get set }
    var anchorPoint: CGPoint { get set }
}

extension SKSpriteNode: AssetNode {}
extension SKVideoNode: AssetNode {}

extension AssetNode {
    var actualSize: CGSize { size / scale }

    var bounds: CGRect {
        CGRect(bounds: actualSize, anchorPoint: anchorPoint)
    }
}

extension SKNode {
    var scale: CGSize {
        get { CGSize(width: xScale, height: yScale) }
        set { xScale = newValue.width; yScale = newValue.height }
    }
}
