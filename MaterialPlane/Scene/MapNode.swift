//
//  MapNode.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/24/26.
//

import AVFoundation
import Foundation
import OSLog
import SpriteKit

/// Node rendering a map.
final class MapNode: SKNode {
    /// Key of the map in the dungeon.
    let key: Dungeon.Key

    /// Map rendered, or `nil` once it has been removed from the dungeon.
    var map: Map?

    /// Sprite node containing the map image.
    let spriteNode: SKSpriteNode?

    /// Video node containing the animated map video.
    let videoNode: SKVideoNode?

    /// Video player.
    private let queuePlayer: AVQueuePlayer?

    /// Video looper.
    private var playerLooper: AVPlayerLooper?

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

    /// Create a node for a map.
    /// - Parameters:
    ///   - key: Key of the map in the dungeon.
    ///   - url: URL of the map's image or video file, as found by its dungeon. The file must exist.
    init(forKey key: Dungeon.Key, url: URL?) {
        self.key = key

        guard let url else {
            preconditionFailure("Failed to find a URL for Map resource")
        }
        guard let contentType = url.contentType else {
            preconditionFailure("Failed to infer content type from map filename")
        }
        if contentType.isSubtype(of: .audiovisualContent) {
            // Both the Dungeon Master and Player views play the video, so keep it silent.
            let queuePlayer = AVQueuePlayer()
            queuePlayer.isMuted = true
            playerLooper = AVPlayerLooper(player: queuePlayer, templateItem: AVPlayerItem(url: url))
            self.queuePlayer = queuePlayer

            let videoNode = SKVideoNode(avPlayer: queuePlayer)
            videoNode.name = "map"
            self.videoNode = videoNode

            spriteNode = nil
        } else if contentType.isSubtype(of: .image) {
            guard let texture = SKTexture(contentsOf: url) else {
                preconditionFailure("Failed to load image data from map")
            }
            let spriteNode = SKSpriteNode(texture: texture)
            spriteNode.name = "map"
            self.spriteNode = spriteNode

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
            videoNode.play()
            loadVideoSize(from: url)
        }
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        preconditionFailure("init(coder:) has not been implemented")
    }

    /// Size the video node to the natural size of the video, once that's been loaded.
    /// - Parameter url: URL of the video file.
    private func loadVideoSize(from url: URL) {
        Task { [weak self] in
            guard let track = try? await AVURLAsset(url: url).loadTracks(withMediaType: .video).first,
                  let (naturalSize, preferredTransform) = try? await track.load(.naturalSize, .preferredTransform)
            else {
                Logger.scene.error("Failed to load video size from map")
                return
            }

            let size = naturalSize.applying(preferredTransform)
            self?.videoNode?.size = CGSize(width: abs(size.width), height: abs(size.height))
            Logger.scene.debug("videoSize ← \(String(describing: self?.videoNode?.size ?? .zero), privacy: .public)")

            // Forget the map the node was last updated from, so that the next `update(from:)` lays the node out
            // with the size of the video rather than finding nothing has changed.
            self?.map = nil
        }
    }

    /// Update the map node.
    /// - Parameter map: Map to update from.
    /// - Returns: `true` if the node was updated.
    func update(from map: Map) -> Bool {
        guard let scene = scene as? DungeonScene else {
            preconditionFailure("update(from:) called while MapNode not in scene")
        }
        guard map != self.map else { return false }
        Logger.scene.debug("🗺️ \(map.asset?.name ?? self.key.uuidString)")

        // Save the camera's position in node coordinates so we can adjust later; except on the initial update,
        // or if the map is off-screen.
        // SpriteKit BUG: `camera.contains(node)` always returns `false`.
        let cameraPosition: CGPoint? = if self.map != nil, contains(scene.cameraNode.position) {
            convert(scene.cameraNode.position, from: scene)
        } else {
            nil
        }

        var didChange = false

        if !position.isAlmostEqual(to: map.position) {
            position = map.position
            Logger.scene.debug("position ← \(String(describing: self.position), privacy: .public)")
            didChange = true
        }

        if !zRotation.isAlmostEqual(to: map.rotation) {
            zRotation = map.rotation
            Logger.scene.debug("zRotation ← \(self.zRotation, privacy: .public)")
            didChange = true
        }

        if let grid = map.grid {
            // The new scale factor is simply the ratio of the dungeon grid size to the map grid size.
            var scaleChange: CGSize?
            let newScale = scene.dungeon.gridSize / abs(grid.size)
            if !scale.isAlmostEqual(to: newScale, tolerance: 1e-6) {
                scaleChange = newScale / scale
                scale = newScale
                Logger.scene.debug("scale ← \(String(describing: self.scale), privacy: .public)")
                didChange = true
            }

            // Grid coordinates can be converted directly to set an anchor point, but we don't just want any anchor
            // point, we want the one closest to the true center. That keeps maps within a grid square of their center
            // position, stops them drifting around, and makes housekeeping preventing overlap much easier.
            var anchorPointChange = CGSize.zero
            let newAnchorPoint = .center + grid.origin.truncatingRemainder(dividingBy: grid.size) / bounds.size
            if !anchorPoint.isAlmostEqual(to: newAnchorPoint, tolerance: 1e-6) {
                anchorPointChange = anchorPoint - newAnchorPoint
                anchorPoint = newAnchorPoint
                Logger.scene.debug("anchorPoint ← \(String(describing: self.anchorPoint), privacy: .public)")
                didChange = true
            }

            // In order to give the illusion that we adjusted the grid, rather than the map, we scale and move the
            // camera too.
            if let cameraPosition, scaleChange != nil || anchorPointChange != .zero {
                // Scaling the camera by the ratio of change in scale gives the appearance it didn't change.
                if let scaleChange {
                    scene.setCamera(scaleBy: .square(scaleChange.max))
                }

                // Moving the camera is trickier, we know where the camera's position was in our coordinates, so
                // converting this back should center the camera on the same position as before. But we have to take
                // into account that changing the anchor point changes the zero point of our coordinate system.
                scene.setCamera(position: convert(cameraPosition, to: scene)
                    + anchorPointChange * convert(bounds.size, to: scene))
            }
        }

        self.map = map
        return didChange
    }
}
