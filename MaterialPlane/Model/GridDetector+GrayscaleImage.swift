//
//  GridDetector+GrayscaleImage.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/3/26.
//

import Accelerate
import CoreGraphics

extension GridDetector {
    /// Grayscale copy of an image, optionally reduced in size.
    struct GrayscaleImage {
        let width: Int
        let height: Int

        /// Value of each pixel, row by row from the top of the image.
        let pixels: [UInt8]

        /// Creates a grayscale copy of an image.
        /// - Parameters:
        ///   - image: Image to copy.
        ///   - longestSide: Length in pixels to reduce the longest side of the image to, if it's longer.
        init?(_ image: CGImage, longestSide: Int? = nil) {
            let imageLongestSide = max(image.width, image.height)
            guard imageLongestSide > 0 else { return nil }

            let scale = if let longestSide {
                min(1, Double(longestSide) / Double(imageLongestSide))
            } else {
                1.0
            }
            let width = max(1, Int((Double(image.width) * scale).rounded()))
            let height = max(1, Int((Double(image.height) * scale).rounded()))

            // Drawing into a grayscale bitmap converts the colors and reduces the size in one step.
            var pixels = [UInt8](repeating: 0, count: width * height)
            let didDraw = pixels.withUnsafeMutableBytes { buffer in
                guard let context = CGContext(data: buffer.baseAddress,
                                              width: width,
                                              height: height,
                                              bitsPerComponent: 8,
                                              bytesPerRow: width,
                                              space: CGColorSpaceCreateDeviceGray(),
                                              bitmapInfo: CGImageAlphaInfo.none.rawValue)
                else { return false }

                context.interpolationQuality = .high
                context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
                return true
            }
            guard didDraw else { return nil }

            self.width = width
            self.height = height
            self.pixels = pixels
        }

        /// Returns the mean value of each column of pixels, within each of the strips the rows are divided into.
        /// - Parameter maximumStripCount: Maximum number of strips to divide the rows into.
        /// - Returns: For each strip, from the top of the image, the mean of each column from the left.
        func columnMeans(maximumStripCount: Int) -> [[Float]] {
            var row = [Float](repeating: 0, count: width)

            return Self.strips(dividing: height, maximumCount: maximumStripCount).map { rows in
                var columnTotals = [Float](repeating: 0, count: width)
                for y in rows {
                    vDSP.convertElements(of: pixels[y * width..<(y + 1) * width], to: &row)
                    columnTotals = vDSP.add(columnTotals, row)
                }
                return vDSP.divide(columnTotals, Float(rows.count))
            }
        }

        /// Returns the mean value of each row of pixels, within each of the strips the columns are divided into.
        /// - Parameter maximumStripCount: Maximum number of strips to divide the columns into.
        /// - Returns: For each strip, from the left of the image, the mean of each row from the top.
        func rowMeans(maximumStripCount: Int) -> [[Float]] {
            let strips = Self.strips(dividing: width, maximumCount: maximumStripCount)
            var row = [Float](repeating: 0, count: width)

            var means = [[Float]](repeating: [Float](repeating: 0, count: height), count: strips.count)
            for y in 0..<height {
                vDSP.convertElements(of: pixels[y * width..<(y + 1) * width], to: &row)
                for (strip, columns) in strips.enumerated() {
                    means[strip][y] = vDSP.mean(row[columns])
                }
            }
            return means
        }

        /// Returns the ranges that divide a length into strips of near equal size.
        /// - Parameters:
        ///   - length: Length to divide, in pixels.
        ///   - maximumCount: Maximum number of strips to divide the length into.
        ///
        /// Fewer strips are returned when the length is too short for each to be worth averaging.
        private static func strips(dividing length: Int, maximumCount: Int) -> [Range<Int>] {
            let count = min(maximumCount, max(1, length / minimumStripLength))
            return (0..<count).map { strip in
                length * strip / count..<length * (strip + 1) / count
            }
        }
    }
}
