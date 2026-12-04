//
//  GridDetector+EdgeProfile.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/3/26.
//

import Accelerate
import Foundation

extension GridDetector {
    /// Spacing of grid lines along each axis of an image, in pixels.
    struct Spacing {
        var x: Double
        var y: Double

        init(x: Double, y: Double) {
            self.x = x
            self.y = y
        }

        /// Creates the spacing of a grid with square grid squares.
        init(square spacing: Double) {
            x = spacing
            y = spacing
        }
    }

    /// Edges along both axes of an image.
    ///
    /// Grid squares are square, so a grid has to show up along both axes at once. The measurements here are the
    /// average of those along each axis.
    struct EdgeProfiles {
        /// Edges between the columns of the image, where vertical grid lines are found.
        let x: EdgeProfile

        /// Edges between the rows of the image, where horizontal grid lines are found.
        let y: EdgeProfile

        /// Creates the profiles of the edges in an image.
        /// - Parameters:
        ///   - image: Image to measure.
        ///   - localAverageRadius: Distance in pixels over which the local average of edge strength is taken.
        init(of image: GrayscaleImage, localAverageRadius: Int) {
            x = EdgeProfile(stripMeans: image.columnMeans(maximumStripCount: stripCount),
                            localAverageRadius: localAverageRadius)
            y = EdgeProfile(stripMeans: image.rowMeans(maximumStripCount: stripCount),
                            localAverageRadius: localAverageRadius)
        }

        /// Returns how similar the edges are to themselves when shifted by each lag up to a maximum.
        func autocorrelation(maximumLag: Int) -> [Double] {
            zip(x.autocorrelation(maximumLag: maximumLag), y.autocorrelation(maximumLag: maximumLag))
                .map { ($0 + $1) / 2 }
        }

        /// Returns the share of edge strength that lines up with a spacing.
        func coherence(atSpacing spacing: Double) -> Double {
            (x.coherence(atSpacing: spacing) + y.coherence(atSpacing: spacing)) / 2
        }

        /// Returns how concentrated the edges are when every grid square is laid on top of each other.
        func concentration(atSpacing spacing: Spacing) -> Double {
            (x.concentration(atSpacing: spacing.x) + y.concentration(atSpacing: spacing.y)) / 2
        }
    }

    /// Edges along one axis of an image.
    ///
    /// The image is collapsed into a single value for each pair of adjacent lines of pixels across the axis: columns
    /// for the x-axis, and rows for the y-axis. That value is how strong the edge between the two lines is.
    struct EdgeProfile {
        /// Strength of the edge between each pair of adjacent lines, relative to those around it.
        ///
        /// Negative where the edge is weaker than those around it.
        let strengths: [Double]

        /// Strength of the edges that are stronger than those around them, and zero elsewhere.
        let edges: [Double]

        /// Number of lines of pixels along the axis.
        var lineCount: Int {
            strengths.count + 1
        }

        // MARK: Measuring edges

        /// Creates the profile of the edges along an axis of an image.
        /// - Parameters:
        ///   - stripMeans: Mean value of the pixels in each line across the axis, for each of the strips that the
        ///     lines are divided into.
        ///   - localAverageRadius: Distance in pixels over which the local average of edge strength is taken.
        ///
        /// Averaging each line in strips, rather than comparing individual pixels, keeps even a faint grid line
        /// since it runs straight along the line, while removing the texture of the artwork around it.
        init(stripMeans: [[Float]], localAverageRadius: Int) {
            let edgeStrengths = Self.edgeStrengths(stripMeans: stripMeans)

            // Artwork is busier in some places than others. What matters is whether an edge stands out from its
            // surroundings, not how strong it is.
            let relativeStrengths = Self.removingLocalAverage(from: edgeStrengths, radius: localAverageRadius)

            strengths = Self.limitingStrongest(relativeStrengths)
            edges = strengths.map { max($0, 0) }
        }

        /// Returns the strength of the edge between each pair of adjacent lines.
        /// - Parameter stripMeans: Mean value of the pixels in each line, for each strip.
        private static func edgeStrengths(stripMeans: [[Float]]) -> [Double] {
            guard let lineCount = stripMeans.first?.count, lineCount > 1 else { return [] }

            // Within each strip, an edge is a change in value from one line to the next.
            let stripDifferences = stripMeans.map { means in
                vDSP.absolute(vDSP.subtract(means.dropFirst(), means.dropLast()))
            }

            return (0..<lineCount - 1).map { line in
                let differences = stripDifferences.map { $0[line] }.sorted()

                // A grid line crosses most of the strips, while the edge of a tree, tent, or wall only crosses a few.
                // The median only responds to the former; the mean keeps some signal where a grid line is partly
                // hidden by the artwork.
                let middle = differences.count / 2
                let median = if differences.count.isMultiple(of: 2) {
                    (differences[middle - 1] + differences[middle]) / 2
                } else {
                    differences[middle]
                }
                return Double(median) + meanEdgeWeight * Double(vDSP.mean(differences))
            }
        }

        /// Returns values with the average of those around them removed.
        /// - Parameters:
        ///   - values: Values to remove the local average from.
        ///   - radius: Number of values either side of each value to average.
        private static func removingLocalAverage(from values: [Double], radius: Int) -> [Double] {
            // A running total gives the sum of any range of values from the difference of two totals.
            var totals = [0.0]
            totals.reserveCapacity(values.count + 1)
            for value in values {
                totals.append(totals[totals.count - 1] + value)
            }

            return values.indices.map { index in
                let lower = max(0, index - radius)
                let upper = min(values.count, index + radius + 1)
                let localAverage = (totals[upper] - totals[lower]) / Double(upper - lower)
                return values[index] - localAverage
            }
        }

        /// Returns values limited to the strength of all but the strongest edges.
        private static func limitingStrongest(_ values: [Double]) -> [Double] {
            let edges = values.filter { $0 > 0 }.sorted()
            guard !edges.isEmpty else { return values }

            // The limit is the quantile of the edges, interpolated between the two nearest.
            let position = edgeLimitQuantile * Double(edges.count - 1)
            let lower = Int(position)
            let upper = min(lower + 1, edges.count - 1)
            let limit = edges[lower] + (edges[upper] - edges[lower]) * (position - Double(lower))

            return values.map { min(max($0, -limit), limit) }
        }

        // MARK: Measuring repetition

        /// Returns how similar the profile is to itself when shifted by each lag up to a maximum.
        /// - Parameter maximumLag: Largest number of lines to shift the profile by.
        /// - Returns: Similarity for each lag from zero, where `1` is identical.
        func autocorrelation(maximumLag: Int) -> [Double] {
            let energy = vDSP.sumOfSquares(strengths)
            guard energy > 0 else { return [Double](repeating: 0, count: maximumLag + 1) }

            return (0...maximumLag).map { lag in
                vDSP.dot(strengths.dropLast(lag), strengths.dropFirst(lag)) / energy
            }
        }

        /// Returns the share of edge strength that lines up with a spacing.
        /// - Parameter spacing: Spacing in pixels.
        /// - Returns: `1` when every edge is a whole number of spacings from every other, decreasing to `0` as they
        ///   spread out between.
        ///
        /// This is the magnitude of the Fourier coefficient of the edges at the spacing, as a share of their total.
        func coherence(atSpacing spacing: Double) -> Double {
            // Treat each edge as a vector whose direction is its position within the spacing. Edges at the same
            // position add up, while edges at different positions cancel each other out.
            var real = 0.0
            var imaginary = 0.0
            var total = 0.0
            for (index, edge) in edges.enumerated() where edge > 0 {
                let angle = 2 * .pi * Double(index) / spacing
                real += edge * cos(angle)
                imaginary -= edge * sin(angle)
                total += edge
            }
            guard total > 0 else { return 0 }

            return (real * real + imaginary * imaginary).squareRoot() / total
        }

        /// Returns the edges with every grid square along the axis laid on top of each other.
        /// - Parameter spacing: Spacing of the grid lines in pixels.
        /// - Returns: Total edge strength at each pixel from the start of a grid square to its end.
        private func folded(atSpacing spacing: Double) -> [Double] {
            let binCount = max(4, Int(spacing.rounded()))
            var bins = [Double](repeating: 0, count: binCount)
            for (index, edge) in edges.enumerated() where edge > 0 {
                // An edge usually falls between two bins, so share it between them by how close it is to each.
                let position = Double(index).truncatingRemainder(dividingBy: spacing) / spacing * Double(binCount)
                let bin = Int(position)
                let fraction = position - Double(bin)
                bins[bin % binCount] += edge * (1 - fraction)
                bins[(bin + 1) % binCount] += edge * fraction
            }
            return bins
        }

        /// Returns how concentrated the edges are when every grid square is laid on top of each other.
        /// - Parameter spacing: Spacing of the grid lines in pixels.
        /// - Returns: `1` when edges are spread evenly through the grid square, increasing as they line up.
        ///
        /// Unlike ``coherence(atSpacing:)``, this is sensitive to edges drifting by as little as a pixel from one
        /// side of the image to the other, so it can resolve the spacing far more precisely.
        func concentration(atSpacing spacing: Double) -> Double {
            let bins = folded(atSpacing: spacing)
            let binCount = bins.count

            var total = 0.0
            var sumOfSquares = 0.0
            for bin in 0..<binCount {
                // Smooth with the bins either side, so an edge moving from one bin to the next changes little.
                let previous = bins[(bin + binCount - 1) % binCount]
                let next = bins[(bin + 1) % binCount]
                let smoothed = (previous + 2 * bins[bin] + next) / 4

                total += smoothed
                sumOfSquares += smoothed * smoothed
            }
            guard total > 0 else { return 0 }

            // The sum of squares is larger the more the total is concentrated into few bins. Scaled like this it is
            // `1` when every bin is the same.
            return sumOfSquares / (total * total) * Double(binCount)
        }

        /// Returns the position within a grid square where edges are most concentrated.
        /// - Parameter spacing: Spacing of the grid lines in pixels.
        /// - Returns: Position in pixels from the start of each spacing along the axis.
        ///
        /// A grid line has an edge on each side, and this is the position between them. Edges elsewhere in the grid
        /// square have no effect on the result.
        func linePosition(atSpacing spacing: Double) -> Double {
            let bins = folded(atSpacing: spacing)
            let binCount = bins.count

            // Look at as many bins either side as a grid line might be wide, wrapping around the ends.
            let halfWidth = max(1, Int((lineHalfWidth * Double(binCount)).rounded()))
            let window = -halfWidth...halfWidth
            func strength(at bin: Int) -> Double {
                bins[(bin + binCount) % binCount]
            }

            // Find the bin with the most edge strength around it.
            var best = (bin: 0, strength: -Double.infinity)
            for bin in 0..<binCount {
                let total = window.reduce(0) { $0 + strength(at: bin + $1) }
                if total > best.strength {
                    best = (bin, total)
                }
            }
            guard best.strength > 0 else { return 0 }

            // The line is at the center of that strength, which may be between bins.
            let center = window.reduce(0) { $0 + Double(best.bin + $1) * strength(at: best.bin + $1) } / best.strength
            return center * spacing / Double(binCount)
        }
    }
}
