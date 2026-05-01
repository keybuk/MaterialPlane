//
//  MeasureNode.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 4/20/26.
//

import OrderedCollections
import SpriteKit

final class MeasureNode: SKShapeNode, RedrawableNode, SelectableNode {
    let key: Dungeon.Key
    var measure: Measure?

    var endpoint = CGPoint.zero

//    enum Endpoint {
//        case point(CGPoint)
//        case token(Dungeon.Key)
//    }

//    var origin = Endpoint.point(.zero)
//    var endpoint: Endpoint?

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

    init(forKey key: Dungeon.Key, measure _: Measure) {
        self.key = key

        let color = colors.randomElement()!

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

        lineCap = .square
        lineJoin = .miter
        lineWidth = 2
        miterLimit = 2

        strokeColor = color.withAlphaComponent(0.8)
        fillColor = color.withAlphaComponent(0.4)

        zPosition = DungeonScene.ZPosition.templates.rawValue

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
        preconditionFailure("init(coder:) has not been implemented")
    }

    override var xScale: CGFloat {
        get { 1 }
        set { preconditionFailure("xScale is not writable") }
    }

    override var yScale: CGFloat {
        get { 1 }
        set { preconditionFailure("yScale is not writable") }
    }

    override var description: String {
        "<\(String(reflecting: type(of: self)))>"
            + super.description.trimmingPrefix("<SKShapeNode>")
    }

    func update(from measure: Measure) -> Bool {
        guard let scene = scene as? DungeonScene else {
            preconditionFailure("update() called while MeasureNode not in scene")
        }
        guard measure != self.measure else { return false }

        var didChange = false

        let newPosition = switch measure.position {
        case let .point(point): point
        case let .token(key): scene.dungeon.tokens[key]!.position
        }

        if !position.isAlmostEqual(to: newPosition) {
            position = newPosition
            print("position ← \(position)")
            didChange = true
        }

        let newEndpoint = switch measure.endpoint {
        case let .point(point): point
        case let .token(key): scene.dungeon.tokens[key]!.position
        }

        if !endpoint.isAlmostEqual(to: newEndpoint) {
            endpoint = newEndpoint
            print("endpoint ← \(endpoint)")
            didChange = true
        }

        let delta = endpoint - position
        let rotation = atan2(delta.height, delta.width)

        if !zRotation.isAlmostEqual(to: rotation) {
            zRotation = rotation
            print("zRotation ← \(zRotation)")
            didChange = true
        }

        if didChange { draw() }

        self.measure = measure
        return didChange
    }

    /// NOTE: not actually Redrawable since not a camera child
    func draw() {
        guard let scene = scene as? DungeonScene else {
            preconditionFailure("draw() called while MeasureNode not in scene")
        }

        print("📏 draw")

        let delta = endpoint - position
        let length = (delta.width * delta.width + delta.height * delta.height).squareRoot()

        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: -10))
        path.addLine(to: CGPoint(x: 0, y: 10))

        path.move(to: .zero)
        path.addLine(to: CGPoint(x: length, y: 0))

        path.move(to: CGPoint(x: length, y: -10))
        path.addLine(to: CGPoint(x: length, y: 10))

        self.path = path

        textNode.position = CGPoint(x: length / 2, y: 0)

        let distance = (length * Dungeon.physicalGridSize) / scene.dungeon.gridSize.minMagnitude
        textNode.isHidden = false

        let label = NSAttributedString(
            string: String(localized: "\(distance, format: .number.rounded(rule: .up, increment: 1)) ft."),
            attributes: textAttributes,
        )
        textNode.attributedText = label
        textNode.zRotation = abs(zRotation) > .pi / 2 ? .pi : 0
    }

    // MARK: - Responder

    private var lastMouseLocation: CGPoint?

    override func mouseDown(with event: NSEvent) {
        guard let scene = scene as? DungeonScene else {
            preconditionFailure("mouseDown(with:) called while MeasureNode not in scene")
        }

        // mouse down might be on token, in which case outline it, draw from its border, and snap to it
        var measure = Measure()

        let mouseDownLocation = event.location(in: scene)
        let mouseDownTokenNode = scene.node(at: mouseDownLocation, withType: TokenNode.self)

        if event.modifierFlags.contains(.option) {
            measure.position = .point(mouseDownLocation)
        } else if let mouseDownTokenNode {
            measure.position = .token(mouseDownTokenNode.key)
            mouseDownTokenNode.outlineColor = strokeColor
        } else {
            measure.position = .point(CGRect(origin: mouseDownLocation, bounds: scene.dungeon.gridSize)
                .snapTo(scene.dungeon.gridSize))
        }

        measure.endpoint = measure.position
        scene.dungeon.templates[key] = measure
        update(from: measure)
    }

    override func mouseDragged(with event: NSEvent) {
        guard let scene = scene as? DungeonScene else {
            preconditionFailure("mouseDragged(with:) called while MeasureNode not in scene")
        }

        var mouseDraggedLocation = event.location(in: scene)
        let mouseDraggedTokenNode = scene.node(at: mouseDraggedLocation, withType: TokenNode.self)

        lastMouseLocation = mouseDraggedLocation
        print("mouseDraggedLocation ← \(lastMouseLocation!)")

//        var measure = scene.dungeon.templates[key]!
        var measure = measure!

        if case let .token(key) = measure.endpoint {
            if case let .token(originKey) = measure.position, key == originKey {}
            else {
                (scene.childNode(withName: key.nodeName) as! TokenNode).outlineColor = .clear
            }
        }

        if event.modifierFlags.contains(.option) {
            measure.endpoint = .point(mouseDraggedLocation)
        } else if let mouseDraggedTokenNode {
            measure.endpoint = .token(mouseDraggedTokenNode.key)
            mouseDraggedTokenNode.outlineColor = strokeColor
        } else {
            measure.endpoint = .point(CGRect(origin: mouseDraggedLocation, bounds: scene.dungeon.gridSize)
                .snapTo(scene.dungeon.gridSize))
        }
        print("endpoint ← \(measure.endpoint)")

        // mouse location/length might be on token

//        setLength(to: mouseDraggedLocation, from: event, in: scene)

        scene.dungeon.templates[key] = measure
        update(from: measure)
    }

    override func mouseUp(with _: NSEvent) {
        guard let scene = scene as? DungeonScene else {
            preconditionFailure("mouseUp(with:) called while MeasureNode not in scene")
        }

        let measure = measure!
        if case let .token(key) = measure.position {
            (scene.childNode(withName: key.nodeName) as! TokenNode).outlineColor = .clear
        }
        if case let .token(key) = measure.endpoint {
            (scene.childNode(withName: key.nodeName) as! TokenNode).outlineColor = .clear
        }

        // scene.dungeon.addMeasure()...
        draw()

        lastMouseLocation = nil
    }

    override func flagsChanged(with _: NSEvent) {
        guard let scene = scene as? DungeonScene else {
            preconditionFailure("flagsChanged(with:) called while MeasureNode not in scene")
        }
        guard let lastMouseLocation else { return }

        print("lastMouseLocation = \(lastMouseLocation)")
//        setLength(to: lastMouseLocation, from: event, in: scene)
//        draw()
    }

    override func mouseCancelled(with _: NSEvent) {
        guard let scene = scene as? DungeonScene else {
            preconditionFailure("mouseCancelled(with:) called while MeasureNode not in scene")
        }

        let measure = measure!
        if case let .token(key) = measure.position {
            (scene.childNode(withName: key.nodeName) as! TokenNode).outlineColor = .clear
        }
        if case let .token(key) = measure.endpoint {
            (scene.childNode(withName: key.nodeName) as! TokenNode).outlineColor = .clear
        }

        lastMouseLocation = nil
    }
}
