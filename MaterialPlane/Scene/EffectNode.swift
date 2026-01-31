//
//  EffectNode.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/17/26.
//

import SpriteKit

class EffectNode: SKShapeNode, RedrawableNode {
    let effect: Effect

    var size: CGFloat {
        didSet {
            draw()
        }
    }

    private let textAttributes: [NSAttributedString.Key: Any]
    private let textNode = SKLabelNode()

    private let colors: [NSColor] = [
        .systemRed,
        .systemYellow,
        .systemOrange,
        .systemGreen,
        .systemCyan,
        .systemBlue,
        .systemPink,
        .systemTeal,
        .systemPurple,
        .systemMint,
        .systemIndigo,
        .systemBrown,
    ]

    init(effect: Effect, size: CGFloat = 0) {
        let color = colors.randomElement()!

        self.effect = effect
        self.size = size

        let fontDescriptor = NSFontDescriptor.preferredFontDescriptor(forTextStyle: .body)
            .withDesign(.serif)?
            .addingAttributes([
                .traits: [NSFontDescriptor.TraitKey.weight: NSFont.Weight.heavy],

            ])
        let font = NSFont(descriptor: fontDescriptor!, size: 14)

        textAttributes = [
            NSAttributedString.Key.font: font!,
            NSAttributedString.Key.foregroundColor: color.withAlphaComponent(0.8),
        ]

        super.init()

        isAntialiased = false
        lineWidth = 2

        strokeColor = color.withAlphaComponent(0.75)
        fillColor = color.withAlphaComponent(0.25)

        zPosition = DungeonScene.ZPosition.ui.rawValue

        textNode.isHidden = true
        textNode.fontColor = strokeColor
        textNode.fontSize = 17
        textNode.fontName = "Courier"
        textNode.horizontalAlignmentMode = .center
        textNode.verticalAlignmentMode = .baseline

        addChild(textNode)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func draw() {
        guard let scene = scene as? DungeonScene else { return }

        let path = CGMutablePath()
        switch effect {
        case .cube:
            path.move(to: CGPoint(x: 0, y: -size / 2))
            path.addLine(to: CGPoint(x: 0, y: size / 2))
            path.addLine(to: CGPoint(x: size, y: size / 2))
            path.addLine(to: CGPoint(x: size, y: -size / 2))
            path.addLine(to: CGPoint(x: 0, y: -size / 2))
        case .cone:
            path.move(to: .zero)
            path.addLine(to: CGPoint(x: size, y: -size / 2))
            path.addLine(to: CGPoint(x: size, y: size / 2))
            path.addLine(to: .zero)
        case .cylinder:
            path.addArc(center: .zero, radius: size, startAngle: 0, endAngle: .pi * 2, clockwise: false)
        case .emanation:
            path.addArc(center: .zero, radius: size, startAngle: 0, endAngle: .pi * 2, clockwise: false)
            path.addArc(
                center: .zero,
                radius: scene.dungeon.gridSize.max / 2,
                startAngle: 0,
                endAngle: .pi * 2,
                clockwise: false,
            )
        case .line:
            path.move(to: CGPoint(x: 0, y: -scene.dungeon.gridSize.max / 2))
            path.addLine(to: CGPoint(x: 0, y: scene.dungeon.gridSize.max / 2))
            path.addLine(to: CGPoint(x: size, y: scene.dungeon.gridSize.max / 2))
            path.addLine(to: CGPoint(x: size, y: -scene.dungeon.gridSize.max / 2))
            path.addLine(to: CGPoint(x: 0, y: -scene.dungeon.gridSize.max / 2))
        case .sphere:
            path.addArc(center: .zero, radius: size, startAngle: 0, endAngle: .pi * 2, clockwise: false)
        default:
            break
        }
        self.path = path

        textNode.position = CGPoint(x: size / 2, y: 0)

        let distance = size / 10
        textNode.isHidden = false

        let label = NSAttributedString(
            string: "\(distance) ft.",
            attributes: textAttributes,
        )
        textNode.attributedText = label
    }
}
