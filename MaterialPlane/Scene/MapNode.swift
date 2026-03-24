//
//  MapNode.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/24/26.
//

import AVFoundation
import Foundation
import SpriteKit

class MapNode: SKNode {
    let key: Dungeon.Key

    /// Sprite node containing the map image.
    let spriteNode: SKSpriteNode?

    /// Video node containing the animated map video
    let videoNode: SKVideoNode?

    /// Video player.
    private let queuePlayer: AVQueuePlayer?

    /// Video looper.
    private var playerLooper: AVPlayerLooper?

    /// Whether the node has been updated.
    private var wasUpdated: Bool = false

    init(forKey key: Dungeon.Key, map: Map) {
        self.key = key

        guard let contentType = Self.contentType(for: map.fileWrapper) else {
            preconditionFailure("Failed to infer content type from map filename")
        }
        if contentType.isSubtype(of: .audiovisualContent) {
            // We have to wait to be able to construct a URL before we can play the item.
            queuePlayer = AVQueuePlayer()
            videoNode = SKVideoNode(avPlayer: queuePlayer!)

            spriteNode = nil
        } else if contentType.isSubtype(of: .image) {
            guard let texture = SKTexture(fileWrapper: map.fileWrapper) else {
                preconditionFailure("Failed to load image data from map")
            }
            spriteNode = SKSpriteNode(texture: texture)

            queuePlayer = nil
            videoNode = nil
        } else {
            preconditionFailure("MapNode instantiated for unknown content type: \(contentType)")
        }

        super.init()

        zPosition = DungeonScene.ZPosition.maps.rawValue

        if let spriteNode {
            addChild(spriteNode)
        } else if let videoNode {
            addChild(videoNode)
        }
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        preconditionFailure("init(coder:) has not been implemented")
    }

    /// Returns the content type of the file in the given wrapper.
    /// - Parameter fileWrapper: File wrapper containing the file.
    /// - Returns: Content type of file or `nil` if none could be found.
    private static func contentType(for fileWrapper: FileWrapper) -> UTType? {
        let url = if let securityScopedFileWrapper = fileWrapper as? SecurityScopedFileWrapper {
            securityScopedFileWrapper.url
        } else if let temporaryFileWrapper = fileWrapper as? TemporaryFileWrapper {
            temporaryFileWrapper.url
        } else if let filename = fileWrapper.filename ?? fileWrapper.preferredFilename {
            URL(filePath: filename)
        } else {
            preconditionFailure("Failed to find a URL for Map resource")
        }

        return url.contentType
    }

    /// Update the map node.
    /// - Parameter map: Map to update from.
    /// - Returns: `true` if the node was updated.
    func update(from map: Map) -> Bool {
        guard let scene = scene as? DungeonScene else {
            preconditionFailure("update(from:) called while MapNode not in scene")
        }
        print("🗺️ \(map.fileWrapper.preferredFilename ?? key.uuidString)")

        var contentDidChange = !wasUpdated
        #if DEBUG
        if contentDidChange {
            scene.camera?.debugNode("Project\(name ?? "")", node: ProjectionNode(projecting: self, color: .purple))
        }
        #endif


        // Save the camera's position in node coordinates so we can adjust later; except on the initial update,
        // or if the map is off-screen.
        // SpriteKit BUG: `camera.contains(node)` always returns `false`.
        let cameraPosition: CGPoint? = if wasUpdated, contains(scene.cameraNode.position) {
            convert(scene.cameraNode.position, from: scene)
        } else {
            nil
        }

        if !position.isAlmostEqual(to: map.position) {
            position = map.position
            print("position ← \(position)")
            contentDidChange = true
        }

        if !zRotation.isAlmostEqual(to: map.rotation) {
            zRotation = map.rotation
            print("zRotation ← \(zRotation)")
            contentDidChange = true
        }

        if let grid = map.grid {
            var scaleChange: CGSize?
            var anchorPointChange: CGSize?

            // Grid coordinates can be converted directly to set an anchor point, but we don't just want any anchor
            // point, we want the one closest to the true center. That keeps maps within a grid square of their center
            // position, stops them drifting around, and makes housekeeping preventing overlap much easier. The scale
            // factor is simply the ratio of the dungeon grid size to the map grid size.
            let newScale = scene.dungeon.gridSize / abs(grid.size)
            let newAnchorPoint = .center + grid.origin.truncatingRemainder(dividingBy: grid.size) / bounds.size

            if !scale.isAlmostEqual(to: newScale, tolerance: 1e-6) {
                scaleChange = newScale / scale
                scale = newScale
                print("scale ← \(scale)")
                contentDidChange = true
            }

            if !anchorPoint.isAlmostEqual(to: newAnchorPoint, tolerance: 1e-6) {
                anchorPointChange = anchorPoint - newAnchorPoint
                anchorPoint = newAnchorPoint
                print("anchorPoint ← \(anchorPoint)")
                contentDidChange = true
            }

            // In order to give the illusion that we adjusted the grid, rather than the map, we scale and move the
            // camera too.
            if let cameraPosition {
                if let scaleChange {
                    // Scaling the camera by the ratio of change in scale gives the appearance it didn't change.
                    scene.setCamera(scaleBy: .square(scaleChange.max))
                }
                if let anchorPointChange {
                    // Moving the camera is trickier, we know where the camera's position was in our coordinates, so
                    // converting this back should center the camera on the same position as before. But we have to take
                    // into account that changing the anchor point changes the zero point of our coordinate system.
                    scene.setCamera(position: convert(cameraPosition, to: scene)
                        + anchorPointChange * convert(bounds.size, to: scene))
                }
            }
        }

        wasUpdated = true
        return contentDidChange
    }

    /// Defines the point in the node's coordinate space that corresponds to the node’s position in its parent's.
    var anchorPoint: CGPoint {
        get {
            if let anchorPoint = spriteNode?.anchorPoint ?? videoNode?.anchorPoint, anchorPoint.isFinite {
                anchorPoint
            } else {
                .center
            }
        }
        set {
            spriteNode?.anchorPoint = newValue
            videoNode?.anchorPoint = newValue
        }
    }

    /// The bounds of the node in its own coordinate space.
    var bounds: CGRect {
        if let size = spriteNode?.size ?? videoNode?.size, size.isFinite {
            CGRect(bounds: size, anchorPoint: anchorPoint)
        } else {
            .zero
        }
    }
}
