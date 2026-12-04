//
//  Map+GridDetection.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/3/26.
//

import AVFoundation
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

extension Map {
    /// Detect the grid drawn into the map image or video at a URL.
    /// - Parameter url: URL containing the map contents.
    /// - Returns: Reference grid square for the map, or `nil` if no grid could be detected.
    ///
    /// The first frame is used for video maps.
    @concurrent
    static func detectGrid(inContentsOf url: URL) async -> CGRect? {
        let isAccessing = url.startAccessingSecurityScopedResource()
        defer {
            if isAccessing {
                url.stopAccessingSecurityScopedResource()
            }
        }

        guard let image = await image(contentsOf: url),
              let cell = GridDetector.detectGrid(in: image)
        else { return nil }

        return grid(fromCell: cell, imageSize: CGSize(width: image.width, height: image.height))
    }

    /// Returns the reference grid square for a grid square in image coordinates.
    /// - Parameters:
    ///   - cell: Grid square in pixel coordinates of the image, with the origin in the top-left.
    ///   - imageSize: Size of the image in pixels.
    /// - Returns: The grid square containing the center of the map, in map coordinates.
    static func grid(fromCell cell: CGRect, imageSize: CGSize) -> CGRect {
        // Map coordinates have their origin in the center of the image, and the y-axis pointing up.
        CGRect(x: origin(nearestBelowZeroOf: cell.minX - imageSize.width / 2, size: cell.width),
               y: origin(nearestBelowZeroOf: imageSize.height / 2 - cell.minY, size: cell.height),
               width: cell.width,
               height: cell.height)
    }

    /// Returns the position of the grid line at, or closest below, zero.
    private static func origin(nearestBelowZeroOf line: CGFloat, size: CGFloat) -> CGFloat {
        let remainder = line.truncatingRemainder(dividingBy: size)
        return remainder > 0 ? remainder - size : remainder
    }

    /// Returns the image, or first frame of the video, at a URL.
    private static func image(contentsOf url: URL) async -> CGImage? {
        guard let contentType = url.contentType else { return nil }

        if contentType.isSubtype(of: .audiovisualContent) {
            let imageGenerator = AVAssetImageGenerator(asset: AVURLAsset(url: url))
            imageGenerator.appliesPreferredTrackTransform = true
            imageGenerator.requestedTimeToleranceBefore = .zero
            imageGenerator.requestedTimeToleranceAfter = .zero
            return try? await imageGenerator.image(at: .zero).image
        } else if contentType.isSubtype(of: .image) {
            guard let imageSource = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
            return CGImageSourceCreateImageAtIndex(imageSource, 0, nil)
        } else {
            return nil
        }
    }
}
