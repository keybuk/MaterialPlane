//
//  DungeonScene.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/16/25.
//

import Carbon.HIToolbox.Events
import FifthEdition
import OrderedCollections
import SpriteKit

final class DungeonScene: SKScene {
    /// Z positions assigned to nodes.
    enum ZPosition: CGFloat {
        case holoGrid
        case maps
        case mapGrids
        case stickers
        case tokens
        case templates
        #if DEBUG
        case debug
        #endif
        case ui
    }

    let dungeon: Dungeon
    let role: Dungeon.Role

    /// URL for the Dungeon document.
    ///
    /// Used against all SwiftUI advice to load video assets, because there's no other way to do it.
    var url: URL? {
        didSet {
            print("url ← \(url?.filePath ?? "—")")
            Task {
                await withTaskGroup { group in
                    for mapNode in childNodes(withType: MapNode.self) {
                        guard let map = dungeon.maps[mapNode.key] else { continue }
                        group.addTask { await mapNode.loadAsset(from: map) }
                    }
                }
            }
        }
    }

    /// Size of a grid square when rendered to the display.
    var displaySize = CGSize.square(72) {
        didSet {
            // Only use a non-square grid if the screen is truly non-square.
            if displaySize.width.isAlmostEqual(to: displaySize.height, tolerance: 2) {
                displaySize = displaySize.constrainedToSquare
            }
            print("displaySize ← \(displaySize)")
        }
    }

    /// The camera node in the scene that determines what part of the scene’s coordinate space is visible in the view.
    var cameraNode: CameraNode {
        get {
            precondition(super.camera != nil, "DungeonScene is missing camera node")
            return super.camera as! CameraNode
        }
        set { super.camera = newValue }
    }

    init(dungeon: Dungeon, role: Dungeon.Role, url: URL? = nil, size: CGSize = .zero) {
        self.dungeon = dungeon
        self.role = role
        self.url = url

        super.init(size: size)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        preconditionFailure("init(coder:) has not been implemented")
    }

    // MARK: -

    // MARK: Lifecycle

    override func sceneDidLoad() {
        addCameraNode()
    }

    override func didMove(to view: SKView) {
        scaleMode = .resizeFill

        // Update the size from the view, triggering didChangeSize()
        size = view.frame.size
    }

    override func didChangeSize(_ oldSize: CGSize) {
        guard size != oldSize else { return }
        print("size ← \(size)")
    }

    // MARK: Update Loop

    /// Whether a camera change has occurred.
    private var cameraDidChange = false

    /// Time interval last camera change occurred.
    private var cameraChangeTime: TimeInterval?

    override func update(_ timeInterval: TimeInterval) {
        #if DEBUG
        debugNode("SceneCenter",
                  visible: dungeon.camera[role].debugOptions[.sceneCenter],
                  node: MarkerNode(.cyan))

        cameraNode.debugNode("CameraCenter",
                             visible: dungeon.camera[role].debugOptions[.cameraCenter],
                             node: MarkerNode(.red))
        #endif

        var contentFrame: CGRect?
        var selectedFrame: CGRect?

        // Update the scene nodes.
        _ = updateMaps(contentFrame: &contentFrame)
        let tokensDidChange = updateTokens(contentFrame: &contentFrame, selectedFrame: &selectedFrame)

        // Update the scene camera properties, and if they changed, the selection node.
        let framesDidChange = updateFrames(contentFrame: contentFrame, selectedFrame: selectedFrame)
        if framesDidChange || tokensDidChange {
            updateSelectionNode(selectedFrame: selectedFrame)
        }

        // Redraw camera-attached nodes.
        for case let node as any RedrawableNode in cameraNode.children {
            node.draw()
        }

//        Task {
        for mapNode in childNodes(withType: MapNode.self) {
//                async let visionFuture = mapNode.visionTexture!.modifyPixelData()
//                async let fogFuture = mapNode.fogTexture!.modifyPixelData()
//
//                let (visionData, visionLength) = await visionFuture
//                memcpy(visionData, mapNode.visionContext!.data, visionLength)
//
//                let (fogData, fogLength) = await fogFuture
//                memcpy(fogData, mapNode.fogContext!.data, fogLength)

            #if DEBUG
            if dungeon.camera[role].debugOptions != debugOptions {
                debugOptions = dungeon.camera[role].debugOptions
                if debugOptions[.showVision] {
                    mapNode.shader = SKShader(fileNamed: "Vision.fsh")
                } else if debugOptions[.showFogOfWar] {
                    mapNode.shader = SKShader(fileNamed: "Fog.fsh")
                } else if debugOptions[.showShaderInput] {
                    mapNode.shader = SKShader(fileNamed: "Combined.fsh")
                } else if debugOptions[.renderFogOfWar] {
                    mapNode.shader = SKShader(fileNamed: "Sobel.fsh")
                } else if debugOptions[.renderDimLight] {
                    mapNode.shader = SKShader(fileNamed: "Greyscale.fsh")
                } else if debugOptions[.renderBrightLight] {
                    mapNode.shader = SKShader(fileNamed: "Original.fsh")
                } else if debugOptions[.renderVision] {
                    mapNode.shader = SKShader(fileNamed: "Render.fsh")
                } else {
                    mapNode.shader = nil
                }

                if debugOptions[.resetFogOfWar] {
                    Task {
                        self.dungeon.camera[self.role].debugOptions[.resetFogOfWar] = false
                    }
                }
            }
            #endif

            if let shader = mapNode.shader,
               let visionContext = mapNode.visionContext,
               let fogContext = mapNode.fogContext
            {
                let visionSize = visionContext.bytesPerRow * visionContext.height
                let visionData = Data(bytes: visionContext.data!, count: visionSize)
                let visionTexture = SKTexture(data: visionData,
                                              size: CGSize(width: visionContext.width,
                                                           height: visionContext.height),
                                              flipped: true)

                let fogSize = fogContext.bytesPerRow * fogContext.height
                let fogData = Data(bytes: fogContext.data!, count: fogSize)
                let fogTexture = SKTexture(data: fogData,
                                           size: CGSize(width: fogContext.width,
                                                        height: fogContext.height),
                                           flipped: true)

                shader.uniforms = [
                    SKUniform(name: "u_texture_size",
                              vectorFloat2: vector_float2(
                                  Float(mapNode.bounds.width),
                                  Float(mapNode.bounds.height),
                              )),
                    SKUniform(name: "u_vision_texture", texture: visionTexture),
                    SKUniform(name: "u_fog_texture", texture: fogTexture),
                ]
            }
        }
//        }

        // Only update the dungeon camera once we have SpriteKit update without a camera change, otherwise we
        // overwhelm SwiftUI with updates.
        if cameraDidChange {
            if cameraChangeTime == nil {
                cameraChangeTime = timeInterval
            }
            cameraDidChange = false
        } else if cameraChangeTime != nil {
            Task {
                self.dungeon.camera.update(self.role) { camera in
                    camera.position = self.cameraNode.position
                    camera.scale = self.cameraNode.scale
                    camera.rotation = self.cameraNode.zRotation
                }
            }
            cameraChangeTime = nil
        }

        cameraNode.update(timeInterval)
    }

    var accumulatedContext: CGContext?
    var debugOptions: Set<Camera.DebugOptions> = []

    /// Update MapNodes from the model Maps.
    /// - Parameter contentFrame: Accumulated content frame.
    /// - Returns: `true` if map nodes were changed.
    func updateMaps(contentFrame: inout CGRect?) -> Bool {
        var mapsDidChange = false
        for (key, map) in dungeon.maps {
            let mapNode = updateNode(withName: key.nodeName, default: MapNode(forKey: key, map: map)) { mapNode in
                let gridNode = GridNode(mapNode: mapNode)
                cameraNode.addChild(gridNode)

                Task {
                    await mapNode.loadAsset(from: map)
                }
            }
            mapsDidChange = mapNode.update(from: map) || mapsDidChange

            #if DEBUG
            cameraNode.debugNode("Project\(key.nodeName)",
                                 visible: dungeon.camera[role].debugOptions[.mapBounds],
                                 node: ProjectionNode(projecting: mapNode, color: .purple))
            #endif

            let frame = mapNode.calculateAccumulatedFrame()
            contentFrame = contentFrame.map { $0.union(frame) } ?? frame

            if mapNode.bounds.size != .zero {
                if mapNode.visionTexture == nil {
                    mapNode.visionTexture = SKMutableTexture(size: mapNode.bounds.size)
                }

                mapNode.visionContext = CGContext(data: nil,
                                                  width: Int(mapNode.bounds.width),
                                                  height: Int(mapNode.bounds.height),
                                                  bitsPerComponent: 8,
                                                  bytesPerRow: 4 * Int(mapNode.bounds.width),
                                                  space: CGColorSpaceCreateDeviceRGB(),
                                                  bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)

                mapNode.visionContext!.setFillColor(.black)
                mapNode.visionContext!.fill(CGRect(origin: .zero, size: mapNode.bounds.size))

                if mapNode.fogTexture == nil {
                    mapNode.fogTexture = SKMutableTexture(size: mapNode.bounds.size)
                }

                if mapNode.fogContext == nil || dungeon.camera[role].debugOptions.contains(.resetFogOfWar) {
                    mapNode.fogContext = CGContext(data: nil,
                                                   width: Int(mapNode.bounds.width),
                                                   height: Int(mapNode.bounds.height),
                                                   bitsPerComponent: 8,
                                                   bytesPerRow: 4 * Int(mapNode.bounds.width),
                                                   space: CGColorSpaceCreateDeviceRGB(),
                                                   bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)

                    mapNode.fogContext!.setFillColor(.black)
                    mapNode.fogContext!.fill(CGRect(origin: .zero, size: mapNode.bounds.size))
                }
            }
        }

        let removedMapNodes = childNodes(withType: MapNode.self)
            .filter { dungeon.maps[$0.key] == nil }
        if !removedMapNodes.isEmpty {
            removeChildren(in: removedMapNodes)
            mapsDidChange = true

            for mapNode in removedMapNodes {
                if let gridNode = gridNode(for: mapNode) {
                    gridNode.removeFromParent()
                }
            }
        }

        return mapsDidChange
    }

    /// Update TokenNodes from the model Tokens.
    /// - Parameters:
    ///   - contentFrame: Accumulated content frame.
    ///   - selectedFrame: Accumulated selected frame.
    /// - Returns: `true` if token nodes were changed.
    func updateTokens(contentFrame: inout CGRect?, selectedFrame: inout CGRect?) -> Bool {
        var tokensDidChange = false
        for (key, token) in dungeon.tokens {
            let tokenNode = updateNode(withName: key.nodeName, default: TokenNode(forKey: key, token: token))
            tokensDidChange = tokenNode.update(from: token) || tokensDidChange

            #if DEBUG
            cameraNode.debugNode("Project\(key.nodeName)",
                                 visible: dungeon.camera[role].debugOptions[.tokenBounds],
                                 node: ProjectionNode(projecting: tokenNode, color: .brown))
            #endif

            let frame = tokenNode.calculateAccumulatedFrame()
            contentFrame = contentFrame.map { $0.union(frame) } ?? frame

            if dungeon.selection.contains(key) {
                selectedFrame = selectedFrame.map { $0.union(frame) } ?? frame
            }

            let (dimRadius, lightRadius) = if token.fileWrapper.preferredFilename!.contains("Gwen") {
                (12, 6)
            } else if token.fileWrapper.preferredFilename!.contains("Finn") {
                (0, 3)
            } else {
                (0, 0)
            }

            #if false
            if let mapNode = node(at: tokenNode.position, withType: MapNode.self) {
                let frame = mapNode.calculateAccumulatedFrame()
                let visionNode = updateNode(withName: "Vision\(mapNode.name!)", default: SKShapeNode()) { visionNode in
                    visionNode.zPosition = ZPosition.stickers.rawValue
                    visionNode.fillColor = .black
                    visionNode.strokeColor = .clear
                }
                visionNode.path = CGPath(rect: frame, transform: nil)
//                visionNode.position = mapNode.position

                let dimNode = visionNode
                    .updateNode(withName: "DimLight\(tokenNode.name!)", default: SKShapeNode()) { dimNode in
                        dimNode.fillColor = NSColor(white: 0.5, alpha: 1.0)
                        dimNode.strokeColor = .clear
                        dimNode.zPosition = ZPosition.stickers.rawValue
                    }
                var path = CGMutablePath()
                path.addArc(center: tokenNode.position,
                            radius: (dungeon.gridSize * CGFloat(dimRadius)).max + tokenNode.size.max / 2,
                            startAngle: 0,
                            endAngle: .pi * 2,
                            clockwise: false)
                dimNode.path = path

//                dimNode.position = tokenNode.position // .zero + (tokenNode.position - mapNode.position)

                let lightNode = visionNode.updateNode(
                    withName: "BrightLight\(tokenNode.name!)",
                    default: SKShapeNode(),
                ) { lightNode in
                    lightNode.strokeColor = .clear
                    lightNode.fillColor = NSColor(white: 1.0, alpha: 1.0)
                    lightNode.zPosition = ZPosition.stickers.rawValue
                }
//                lightNode.position = tokenNode.position // .zero + (tokenNode.position - mapNode.position)
                path = CGMutablePath()
                path.addArc(center: tokenNode.position,
                            radius: (dungeon.gridSize * CGFloat(lightRadius)).max + tokenNode.size.max / 2,
                            startAngle: 0,
                            endAngle: .pi * 2,
                            clockwise: false)
                lightNode.path = path

                view?.texture(from: visionNode)
            }
            #endif

            if let mapNode = node(at: tokenNode.position, withType: MapNode.self) {
                let tokenPosOnMap = convert(tokenNode.position, to: mapNode)
                let tokenSizeOnMap = convert(tokenNode.size, to: mapNode)
                let gridSizeOnMap = convert(dungeon.gridSize, to: mapNode)

                if dimRadius > 0 {
                    let path = CGMutablePath()
                    path.addArc(center: .zero + (tokenPosOnMap - mapNode.bounds.min),
                                radius: (gridSizeOnMap * CGFloat(dimRadius)).max + tokenSizeOnMap.max / 2,
                                startAngle: 0,
                                endAngle: .pi * 2,
                                clockwise: false)
                    mapNode.visionContext?.addPath(path)

                    mapNode.visionContext?.setFillColor(CGColor(red: 0.5, green: 0.5, blue: 0.5, alpha: 1))
                    mapNode.visionContext?.fillPath()

                    mapNode.fogContext?.addPath(path)

                    mapNode.fogContext?.setFillColor(.white)
                    mapNode.fogContext?.fillPath()
                }

                if lightRadius > 0 {
                    let path = CGMutablePath()
                    path.addArc(center: .zero + (tokenPosOnMap - mapNode.bounds.min),
                                radius: (gridSizeOnMap * CGFloat(lightRadius)).max + tokenSizeOnMap.max / 2,
                                startAngle: 0,
                                endAngle: .pi * 2,
                                clockwise: false)
                    mapNode.visionContext?.addPath(path)

                    mapNode.visionContext?.setFillColor(.white)
                    mapNode.visionContext?.fillPath()

                    mapNode.fogContext?.addPath(path)

                    mapNode.fogContext?.setFillColor(.white)
                    mapNode.fogContext?.fillPath()
                }
            }
        }

        let removedTokenNodes = childNodes(withType: TokenNode.self)
            .filter { dungeon.tokens[$0.key] == nil }
        if !removedTokenNodes.isEmpty {
            removeChildren(in: removedTokenNodes)
            tokensDidChange = true
        }

        return tokensDidChange
    }

    /// Update scene camera properties.
    /// - Parameters:
    ///   - contentFrame: Accumulated content frame.
    ///   - selectedFrame: Accumulated selected frame.
    /// - Returns: `true` if scene camera properites were changed.
    func updateFrames(contentFrame: CGRect?, selectedFrame: CGRect?) -> Bool {
        var framesDidChange = false

        // Ideally we'd use the safe area for fitting content, with the camera center in the center of the safe area,
        // rather than the view. Unfortunately it doesn't seem that there's any way to get SpriteKit to do that, the
        // camera is fixed at the view center.
        let safeAreaInsets = view?.safeAreaInsets ?? .zero
        let fittedArea = CGRect(origin: .zero, size: size).insetBy(safeAreaInsets.centered)

        let camera = dungeon.camera[role]

        // Convert fittedArea into scene coordinates to give the visible portion of the scene.
        let size = convert(fittedArea.size, from: cameraNode)
        if !camera.size.isAlmostEqual(to: size, tolerance: Camera.tolerance) {
            print("size ← \(size)")
            framesDidChange = true
        }

        // Transform contentFrame, applying the inverse of the camera rotation, to provide a frame that fits the
        // rotated scene.
        let contentFrame = (contentFrame ?? .zero).rotated(by: -cameraNode.zRotation)
        let fittedPosition = contentFrame.mid
        if !camera.fittedPosition.isAlmostEqual(to: fittedPosition, tolerance: Camera.tolerance) {
            print("fittedPosition ← \(fittedPosition)")
            framesDidChange = true
        }

        let fittedScale: CGSize = fittedArea.size != .zero
            ? .square((contentFrame.size / fittedArea.size).max)
            : .zero
        if !camera.fittedScale.isAlmostEqual(to: fittedScale, tolerance: Camera.tolerance) {
            print("fittedScale ← \(fittedScale)")
            framesDidChange = true
        }

        // Transform selectedFrame, applying the inverse of the camera rotation, to provide a frame that fits the
        // rotated selection.
        let selectedFrame = (selectedFrame ?? .zero).rotated(by: -cameraNode.zRotation)
        let selectedPosition = selectedFrame.mid
        if !camera.selectedPosition.isAlmostEqual(to: selectedPosition, tolerance: Camera.tolerance) {
            print("selectedPosition ← \(selectedPosition)")
            framesDidChange = true
        }

        let selectedScale: CGSize = fittedArea.size != .zero
            ? .square((selectedFrame.size / fittedArea.size).max)
            : .zero
        if !camera.selectedScale.isAlmostEqual(to: selectedScale, tolerance: Camera.tolerance) {
            print("selectedScale ← \(selectedScale)")
            framesDidChange = true
        }

        let actualSizeScale = dungeon.gridSize / displaySize
        if !camera.actualSizeScale.isAlmostEqual(to: actualSizeScale, tolerance: Camera.tolerance) {
            print("actualSizeScale ← \(actualSizeScale)")
            framesDidChange = true

            // Update camera scale to new 1:1 scale if at previous 1:1 scale.
            if camera.scale.isAlmostEqual(to: camera.actualSizeScale, tolerance: Camera.tolerance) {
                setCamera(scale: actualSizeScale)
            }
        }

        if framesDidChange {
            Task {
                self.dungeon.camera.update(self.role) { camera in
                    camera.size = size
                    camera.fittedPosition = fittedPosition
                    camera.fittedScale = fittedScale
                    camera.selectedPosition = selectedPosition
                    camera.selectedScale = selectedScale
                    camera.actualSizeScale = actualSizeScale
                }
            }
        }

        return framesDidChange
    }

    // MARK: -

    // MARK: Camera

    /// Adds the camera node to the scene.
    @discardableResult
    func addCameraNode() -> CameraNode {
        let cameraNode = CameraNode()

        // Set the initial camera position.
        cameraNode.position = dungeon.camera[role].position
        cameraNode.scale = dungeon.camera[role].scale
        cameraNode.zRotation = dungeon.camera[role].rotation

        addChild(cameraNode)
        self.cameraNode = cameraNode

        if role == .dungeonMaster {
            let gridNode = GridNode()
            cameraNode.addChild(gridNode)
        }

        return cameraNode
    }

    /// Set SpriteKit camera parameters.
    /// - Parameters:
    ///   - position: New position for the camera, or `nil` to leave unchanged.
    ///   - vector: Vector to move the camera position by, or `nil` to leave unchanged.
    ///   - scale: New scale for the camera, or `nil` to leave unchanged.
    ///   - factor: Factor to scale the camera by, or `nil` to leave unchanged.
    ///   - zRotation: New rotation for the camera, or `nil` to leave unchanged.
    ///   - angle: Angle to rotate the camera by, or `nil` to leave unchanged.
    ///
    /// Parameters are applied in argument order.
    func setCamera(position: CGPoint? = nil,
                   moveBy vector: CGSize? = nil,
                   scale: CGSize? = nil,
                   scaleBy factor: CGSize? = nil,
                   zRotation: CGFloat? = nil,
                   rotateBy angle: CGFloat? = nil)
    {
        if let position,
           !cameraNode.position.isAlmostEqual(to: position, tolerance: Camera.tolerance)
        {
            cameraNode.position = position
            print("🎥 ← \(cameraNode.position)")
            cameraDidChange = true
        }

        if let vector,
           !cameraNode.position.isAlmostEqual(to: cameraNode.position + vector, tolerance: Camera.tolerance)
        {
            cameraNode.position += vector
            print("🎥 ← \(cameraNode.position) = \(cameraNode.position - vector) + \(vector)")
            cameraDidChange = true
        }

        if let scale,
           scale.min > 0,
           !cameraNode.scale.isAlmostEqual(to: scale, tolerance: Camera.tolerance)
        {
            cameraNode.scale = scale
            print("📏 ← \(cameraNode.scale)")
            cameraDidChange = true
        }

        if let factor,
           factor.min > 0,
           !cameraNode.scale.isAlmostEqual(to: cameraNode.scale * factor, tolerance: Camera.tolerance)
        {
            cameraNode.scale *= factor
            print("📏 ← \(cameraNode.scale) = \(cameraNode.scale / factor) * \(factor)")
            cameraDidChange = true
        }

        if let zRotation,
           !cameraNode.zRotation.isAlmostEqual(to: zRotation, tolerance: Camera.tolerance)
        {
            cameraNode.zRotation = zRotation
            print("📐 ← \(cameraNode.zRotation)")
            cameraDidChange = true
        }

        if let angle,
           !cameraNode.zRotation.isAlmostEqual(to: cameraNode.zRotation + angle, tolerance: Camera.tolerance)
        {
            cameraNode.zRotation += angle
            print("📐 ← \(cameraNode.zRotation) = \(cameraNode.zRotation - angle) + \(angle)")
            cameraDidChange = true
        }
    }

    // MARK: Grids

    /// Returns the grid node overlaying the given node,
    /// - Parameter mapNode: Node the grid node is overlaying.
    /// - Returns: Grid node that overlays the given node, or `nil` if none exists.
    func gridNode(for mapNode: MapNode? = nil) -> GridNode? {
        cameraNode
            .children
            .first { $0 is GridNode && ($0 as! GridNode).mapNode == mapNode } as? GridNode
    }

    // MARK: Selection

    /// Updates SelectionNode.
    /// - Returns: Selection node or `nil` if there is no selection.
    @discardableResult
    func updateSelectionNode(selectedFrame: CGRect?) -> SelectionNode? {
        guard role == .dungeonMaster else { return nil }

        var selectionNode = cameraNode.childNode(withType: SelectionNode.self)
        if dungeon.selection.isEmpty {
            selectionNode?.removeFromParent()
            selectionNode = nil
        } else if selectionNode == nil {
            selectionNode = SelectionNode()
            cameraNode.addChild(selectionNode!)
        }

        selectionNode?.rect = selectedFrame ?? .zero

        return selectionNode
    }

    // MARK: - Responder

    /// Location of mouseDown event.
    private var mouseDownLocation: CGPoint?

    /// Key of token mouseDown event occurred within.
    private var mouseDownKey: Dungeon.Key?

    /// Distance of last mouseDragged event from ``mouseDownLocation`` in scene coordinates.
    private var lastDragMovement: CGSize?

    override func mouseDown(with event: NSEvent) {
        mouseDownLocation = event.location(in: self)
        mouseDownKey = node(at: mouseDownLocation!, withType: TokenNode.self)?.key

        let operation = SelectNode.Operation(modifierFlags: event.keyModifierFlags)
        let selectionNode = node(at: mouseDownLocation!, withType: SelectionNode.self)

        if operation != .replace || (selectionNode == nil && mouseDownKey == nil)
            || cameraNode.childNode(withType: SelectNode.self) != nil
        {
            // Begin a selection box anytime ⌘ or ⌘ ⇧ are held down, or when the mouse down event occurs outside of
            // the existing selection box and not on something selectable.
            cameraNode.updateNode(default: SelectNode())
                .mouseDown(with: event)
        } else if selectionNode == nil, let mouseDownKey {
            // When the mouse down event occurs on something selectable outside the existing selection box, replace
            // the selection with it, and continue handling events with the new selection.
            dungeon.select([mouseDownKey])
        }
    }

    override func mouseDragged(with event: NSEvent) {
        if let selectNode = cameraNode.childNode(withType: SelectNode.self) {
            selectNode.mouseDragged(with: event)
        } else if let mouseDownLocation {
            // Delay considering a token dragged until it's moved at least a single point, otherwise a slightly
            // enthusiastic tap can snap a token to the grid unintentionally.
            let dragMovement = event.location(in: self) - mouseDownLocation
            guard lastDragMovement != nil || dragMovement.maxMagnitude >= 1 else { return }

            // Save the mouse movement before constraining so we can toggle back and forth with ⌥ without
            // having to wiggle the mouse.
            lastDragMovement = dragMovement

            dragSelection(by: dragMovement, for: event)
        }
    }

    private func snapMovement(_ movement: CGSize, for event: NSEvent) -> CGSize {
        // Snap dragging to the grid, unless ⌥ is being held.
        // What we snap to the grid depends on the mouse down location, if on a token we snap that token to the grid
        // with everything else making the same relative movement, otherwise we snap the movement itself to multiples
        // of the grid size.
        if event.modifierFlags.contains(.option) {
            movement
        } else if let mouseDownKey, let mouseDownToken = dungeon.tokens[mouseDownKey] {
            CGRect(origin: mouseDownToken.position + movement, bounds: mouseDownToken.size)
                .snapTo(dungeon.gridSize)
                - mouseDownToken.position
        } else {
            movement.rounded(toMultipleOf: dungeon.gridSize)
        }
    }

    private func dragSelection(by dragMovement: CGSize, for event: NSEvent) {
        let movement = snapMovement(dragMovement, for: event)

        for key in dungeon.selection {
            guard let token = dungeon.tokens[key],
                  let tokenNode = childNode(withName: key.nodeName) else { continue }

            tokenNode.position = token.position + movement
        }
    }

    override func mouseUp(with event: NSEvent) {
        if let selectNode = cameraNode.childNode(withType: SelectNode.self) {
            selectNode.mouseUp(with: event)
            selectNode.removeFromParent()
        } else if let lastDragMovement {
            dungeon.moveTokens(dungeon.selection,
                               by: snapMovement(lastDragMovement, for: event))
        }

        mouseDownLocation = nil
        mouseDownKey = nil
        lastDragMovement = nil
    }

    override func mouseCancelled(with event: NSEvent) {
        if let selectNode = cameraNode.childNode(withType: SelectNode.self) {
            selectNode.mouseCancelled(with: event)
            selectNode.removeFromParent()
        } else if lastDragMovement != nil {
            for key in dungeon.selection {
                guard let token = dungeon.tokens[key],
                      let tokenNode = childNode(withName: key.nodeName) as? TokenNode else { continue }

                tokenNode.position = token.position
            }
        }

        mouseDownLocation = nil
        mouseDownKey = nil
        lastDragMovement = nil
    }

    override func flagsChanged(with event: NSEvent) {
        guard let lastDragMovement else { return }
        dragSelection(by: lastDragMovement, for: event)
    }

    override func keyDown(with event: NSEvent) {
        let keyCode = Int(event.keyCode)
        let keyModifierFlags = event.keyModifierFlags.subtracting([.capsLock])

        // Arrow keys move selection by grid squares.
        switch keyCode {
        case kVK_LeftArrow where keyModifierFlags.isSubset(of: [.function, .numericPad]):
            dungeon.moveTokens(dungeon.selection,
                               by: CGSize(width: -dungeon.gridSize.width, height: 0))
        case kVK_RightArrow where keyModifierFlags.isSubset(of: [.function, .numericPad]):
            dungeon.moveTokens(dungeon.selection,
                               by: CGSize(width: dungeon.gridSize.width, height: 0))
        case kVK_UpArrow where keyModifierFlags.isSubset(of: [.function, .numericPad]):
            dungeon.moveTokens(dungeon.selection,
                               by: CGSize(width: 0, height: dungeon.gridSize.height))
        case kVK_DownArrow where keyModifierFlags.isSubset(of: [.function, .numericPad]):
            dungeon.moveTokens(dungeon.selection,
                               by: CGSize(width: 0, height: -dungeon.gridSize.height))
        default: break
        }
    }
}
