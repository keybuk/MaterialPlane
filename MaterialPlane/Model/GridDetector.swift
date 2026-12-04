//
//  GridDetector.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/3/26.
//

import CoreGraphics
import Foundation

/// Detects the square grid drawn over, or implied by, the artwork of a map.
///
/// A grid is one of the few things in map artwork that repeats at a fixed spacing along entire rows and columns of
/// the image, so rather than looking for lines or squares, detection looks for that repetition:
///
/// 1. **Measure edges.** Each axis of the image is collapsed into an ``EdgeProfile``, a list of how strong the edge
///    is between each pair of adjacent columns, or rows, of pixels. Grid lines show up as regularly spaced edges.
/// 2. **Find the approximate spacing.** A reduced copy of the image, free of the compression noise of the original,
///    is searched for the distance at which its edges repeat. If nothing is found, a larger copy is searched in case
///    the grid was too fine to survive being reduced.
/// 3. **Refine the spacing.** The image itself is searched for the exact spacing at which the edges of every grid
///    square, laid on top of each other, line up. How well they line up decides whether there is a grid at all.
/// 4. **Prefer whole numbers.** Maps are overwhelmingly drawn as a whole number of grid squares, a whole number of
///    pixels each, so those spacings are preferred as long as the edges line up just as well with them.
/// 5. **Position the lines.** The grid lines are placed where the edges, laid on top of each other, are strongest.
///
/// The steps are implemented in order below; the measurements they rely on are in ``EdgeProfile``, and the
/// preparation of the image in ``GrayscaleImage``.
enum GridDetector {
    // MARK: Tuning

    // Measuring edges.

    /// Number of strips the image is averaged in along the direction of the grid lines.
    static let stripCount = 24

    /// Fewest pixels that a strip may be averaged over.
    static let minimumStripLength = 8

    /// Weight of the mean edge strength of the strips, relative to their median.
    static let meanEdgeWeight = 0.25

    /// Distance over which the local average of edge strength is taken, in pixels of the reduced image.
    static let localAverageRadius = 15

    /// Fraction of edges that are weaker than the limit applied to edge strength.
    ///
    /// Grid lines are faint compared to the borders, walls, and titles drawn on a map, and limiting edge strength
    /// stops those from drowning out the grid.
    static let edgeLimitQuantile = 0.9

    // Finding the approximate spacing.

    /// Lengths in pixels of the longest side of the reduced copies of the image, in the order they are tried.
    ///
    /// The smaller the copy, the less texture and compression noise there is to mistake for a grid, but a grid of
    /// many small squares only survives in a larger one.
    static let reducedImageLengths = [1024, 2048]

    /// Smallest grid spacing to consider, in pixels of the reduced image.
    static let minimumSpacing = 12

    /// Fewest grid squares that must fit along the shortest side of the image.
    static let minimumSquares = 4

    /// Autocorrelation peaks at least this fraction of the strongest are candidates for the grid spacing.
    static let candidatePeakRatio = 0.6

    /// Fewest pixels either side of a multiple of the spacing that the autocorrelation is expected to peak within.
    static let harmonicTolerance = 2

    /// How strong the autocorrelation must be at three times the spacing, relative to twice the spacing.
    static let harmonicRatio = 0.5

    /// Range either side of the spacing found by autocorrelation searched for a more precise one, as a fraction.
    static let correlationRefinementRange = 0.04

    /// Number of spacings tried across ``correlationRefinementRange``.
    static let correlationRefinementSteps = 160

    /// Minimum share of edge strength that must line up with the grid for a detection to be trusted.
    static let minimumCoherence = 0.3

    /// Minimum share of edge strength along each axis alone that must line up with the grid.
    ///
    /// Lines of text repeat down a page, and the sides of hexes repeat along one axis of a hex map, but neither
    /// repeats along both axes at the same spacing as a square grid does.
    static let minimumAxisCoherence = 0.2

    // Refining the spacing.

    /// Range either side of the approximate spacing searched in the image itself, as a fraction of the spacing.
    static let refinementRange = 0.01

    /// Furthest that grid lines may drift across the image between one spacing tried and the next, in pixels.
    static let refinementDrift = 0.25

    /// Minimum concentration of edges at the grid spacing for a detection to be trusted.
    ///
    /// Maps without a grid stay close to `1`, the value for edges spread evenly between the grid lines.
    static let minimumConcentration = 1.75

    // Preferring whole numbers.

    /// How well edges must line up with a whole spacing, relative to the best spacing found, for it to be preferred.
    ///
    /// Artwork with a crisp grid lines up noticeably worse with a spacing that is even slightly off, while the
    /// hand-drawn edges of tiles line up about as well with any spacing close to the true one.
    static let wholeSpacingRatio = 0.95

    /// Largest difference between the width and height of a grid square, as a fraction of the width, for a whole
    /// number of them across the image to still be considered square.
    static let squareTolerance = 0.01

    // Positioning the lines.

    /// Distance either side of a grid line, as a fraction of the spacing, within which edges belong to that line.
    static let lineHalfWidth = 0.05

    /// Furthest from the edge of the image, as a fraction of the spacing, that a grid dividing the image exactly is
    /// still assumed to start at the edge.
    static let edgeAlignmentTolerance = 0.05

    // MARK: Detection

    /// Detect the grid in a map image.
    /// - Parameter image: Map image.
    /// - Returns: A grid square in pixel coordinates of `image`, with the origin in the top-left, or `nil` if no grid
    ///   could be detected.
    ///
    /// The returned square is the one closest to the top-left of the image, where grid lines intersect.
    static func detectGrid(in image: CGImage) -> CGRect? {
        for reducedImageLength in reducedImageLengths {
            if let grid = detectGrid(in: image, reducedTo: reducedImageLength) {
                return grid
            }

            // A larger copy is no different once the image itself has been searched.
            if max(image.width, image.height) <= reducedImageLength {
                break
            }
        }

        return nil
    }

    /// Detect the grid in a map image, using a reduced copy of a given size to find its approximate spacing.
    /// - Parameters:
    ///   - image: Map image.
    ///   - reducedImageLength: Length in pixels of the longest side of the reduced copy.
    /// - Returns: A grid square in pixel coordinates of `image`, or `nil` if no grid could be detected.
    private static func detectGrid(in image: CGImage, reducedTo reducedImageLength: Int) -> CGRect? {
        // Steps 1 and 2: measure the edges in a reduced copy of the image, and find the approximate grid spacing.
        guard let reducedImage = GrayscaleImage(image, longestSide: reducedImageLength) else { return nil }
        let reducedProfiles = EdgeProfiles(of: reducedImage, localAverageRadius: localAverageRadius)
        guard let reducedSpacing = approximateSpacing(in: reducedProfiles) else { return nil }

        // Convert that spacing to pixels of the image itself. Since the size of the reduced copy is rounded to whole
        // pixels, the scale along each axis is slightly different.
        let xScale = Double(reducedImage.width) / Double(image.width)
        let yScale = Double(reducedImage.height) / Double(image.height)
        let roughSpacing = (reducedSpacing / xScale + reducedSpacing / yScale) / 2

        // Steps 1 and 3: measure the edges in the image itself, unless it was small enough to not need reducing, and
        // refine the grid spacing.
        let profiles: EdgeProfiles
        if reducedImage.width < image.width || reducedImage.height < image.height {
            guard let fullImage = GrayscaleImage(image) else { return nil }

            // Take the local average over the same part of the artwork as in the reduced copy.
            let radius = Int((Double(localAverageRadius) / min(xScale, yScale)).rounded())
            profiles = EdgeProfiles(of: fullImage, localAverageRadius: radius)
        } else {
            profiles = reducedProfiles
        }
        guard let refined = refinedSpacing(near: roughSpacing, in: profiles) else { return nil }

        // Step 4: prefer a whole number of grid squares, or of pixels.
        let grid = preferredSpacing(near: refined.spacing, concentration: refined.concentration, in: profiles)

        // Step 5: position the grid lines.
        return CGRect(x: firstLinePosition(in: profiles.x, spacing: grid.spacing.x, dividesImage: grid.dividesImage),
                      y: firstLinePosition(in: profiles.y, spacing: grid.spacing.y, dividesImage: grid.dividesImage),
                      width: grid.spacing.x,
                      height: grid.spacing.y)
    }

    // MARK: Step 2: Find the approximate spacing

    /// Returns the approximate spacing of the grid in an image.
    /// - Parameter profiles: Edges of the image.
    /// - Returns: Spacing of the grid lines in pixels, or `nil` if the edges don't repeat.
    private static func approximateSpacing(in profiles: EdgeProfiles) -> Double? {
        // Only consider spacings that fit enough grid squares into the image to be sure they repeat.
        let maximumLag = min(profiles.x.strengths.count, profiles.y.strengths.count) / minimumSquares
        guard maximumLag > minimumSpacing + harmonicTolerance else { return nil }

        // The autocorrelation measures how similar the edges are to themselves when shifted by each number of pixels,
        // the lag. When the lag is the spacing of the grid, every grid line lands on top of another.
        let correlation = profiles.autocorrelation(maximumLag: maximumLag)
        guard let lag = fundamentalLag(in: correlation) else { return nil }

        // The autocorrelation only resolves whole pixels, so search either side of the lag for the spacing that the
        // most edges line up with.
        var best = (spacing: Double(lag), coherence: 0.0)
        for step in 0...correlationRefinementSteps {
            let fraction = Double(step) / Double(correlationRefinementSteps)
            let spacing = Double(lag) * (1 + correlationRefinementRange * (2 * fraction - 1))
            let coherence = profiles.coherence(atSpacing: spacing)
            if coherence > best.coherence {
                best = (spacing, coherence)
            }
        }

        // Too few of the edges being part of whatever repeats means it's the artwork, not a grid.
        guard best.coherence >= minimumCoherence else { return nil }

        // A grid repeats along both axes; text and hexes only repeat along one.
        let weakestAxisCoherence = min(profiles.x.coherence(atSpacing: best.spacing),
                                       profiles.y.coherence(atSpacing: best.spacing))
        guard weakestAxisCoherence >= minimumAxisCoherence else { return nil }

        return best.spacing
    }

    /// Returns the lag of an autocorrelation that corresponds to the spacing of the grid.
    /// - Parameter correlation: Autocorrelation of the edges of an image, for each lag from zero.
    /// - Returns: Lag in pixels, or `nil` if the autocorrelation has no suitable peaks.
    private static func fundamentalLag(in correlation: [Double]) -> Int? {
        let maximumLag = correlation.count - 1

        // The edges are most similar to themselves at the lags where the autocorrelation peaks.
        let peaks = (minimumSpacing..<maximumLag).filter { lag in
            correlation[lag] > 0 && correlation[lag] > correlation[lag - 1] && correlation[lag] >= correlation[lag + 1]
        }
        guard let strongestPeak = peaks.map({ correlation[$0] }).max() else { return nil }

        /// Returns the strongest autocorrelation within a few pixels of a lag.
        func strength(near lag: Int) -> Double {
            correlation[max(0, lag - harmonicTolerance)...min(maximumLag, lag + harmonicTolerance)].max() ?? 0
        }

        /// Returns whether the autocorrelation also peaks at three times a lag.
        ///
        /// Grid lines land on top of each other at every multiple of their spacing. The two edges of each grid line
        /// can also give a peak at half the spacing, but then there is nothing at three halves of it.
        func repeatsAtEveryMultiple(of lag: Int) -> Bool {
            // Give the benefit of the doubt when three times the lag is beyond what was measured.
            guard 3 * lag + harmonicTolerance <= maximumLag else { return true }

            return strength(near: 3 * lag) >= harmonicRatio * strength(near: 2 * lag)
        }

        // Peaks at multiples of the spacing are about as strong as the one at the spacing itself, so the spacing is
        // the shortest lag with a strong peak.
        return peaks.first { lag in
            correlation[lag] >= candidatePeakRatio * strongestPeak && repeatsAtEveryMultiple(of: lag)
        }
    }

    // MARK: Step 3: Refine the spacing

    /// Returns the spacing of the grid in an image, refined from an approximate spacing.
    /// - Parameters:
    ///   - approximateSpacing: Approximate spacing of the grid lines in pixels.
    ///   - profiles: Edges of the image.
    /// - Returns: Spacing of the grid lines in pixels, and how concentrated the edges are at that spacing, or `nil` if
    ///   the edges don't line up well enough at any spacing to be a grid.
    private static func refinedSpacing(near approximateSpacing: Double, in profiles: EdgeProfiles)
        -> (spacing: Double, concentration: Double)?
    {
        // A small error in the spacing adds up across the image, so try spacings close enough together that the
        // grid lines at the far side of the image can't fall between two of them.
        let longestSide = Double(max(profiles.x.lineCount, profiles.y.lineCount))
        let stepCount = max(2, Int((2 * refinementRange * longestSide / refinementDrift).rounded(.up)))
        let step = 2 * refinementRange * approximateSpacing / Double(stepCount)
        let spacings = (0...stepCount).map { approximateSpacing * (1 - refinementRange) + step * Double($0) }
        let concentrations = spacings.map { profiles.concentration(atSpacing: Spacing(square: $0)) }

        // Find the spacing at which the edges are most concentrated.
        var peak = 0
        for index in concentrations.indices where concentrations[index] > concentrations[peak] {
            peak = index
        }

        // The true spacing lies somewhere between the spacings tried, so fit a curve through the peak and its
        // neighbors to estimate where.
        var spacing = spacings[peak]
        if peak > 0, peak < stepCount {
            spacing += step * parabolaPeakOffset(concentrations[peak - 1],
                                                 concentrations[peak],
                                                 concentrations[peak + 1])
        }
        let concentration = max(concentrations[peak], profiles.concentration(atSpacing: Spacing(square: spacing)))

        // Edges that are spread throughout the grid squares, rather than concentrated on their lines, aren't a grid.
        guard concentration >= minimumConcentration else { return nil }
        return (spacing, concentration)
    }

    /// Returns the position of the peak of a parabola through three equally spaced values.
    /// - Returns: Position of the peak relative to the middle value, as a fraction of the distance between values, or
    ///   zero if the parabola has no peak.
    private static func parabolaPeakOffset(_ before: Double, _ middle: Double, _ after: Double) -> Double {
        let curvature = before - 2 * middle + after
        guard curvature < 0 else { return 0 }

        return (before - after) / (2 * curvature)
    }

    // MARK: Step 4: Prefer whole numbers

    /// Returns the spacing most likely intended by the artist, given the spacing measured.
    /// - Parameters:
    ///   - spacing: Spacing of the grid lines in pixels.
    ///   - concentration: How concentrated the edges are at `spacing`.
    ///   - profiles: Edges of the image.
    /// - Returns: Spacing of the grid lines in pixels along each axis, and whether the image is a whole number of
    ///   grid squares in size.
    private static func preferredSpacing(near spacing: Double, concentration: Double, in profiles: EdgeProfiles)
        -> (spacing: Spacing, dividesImage: Bool)
    {
        /// Returns whether a spacing is close enough to the measured spacing to be the same grid.
        func isNearMeasured(_ candidate: Double) -> Bool {
            abs(candidate - spacing) < refinementRange * spacing
        }

        /// Returns whether the edges line up with a spacing about as well as with the measured spacing.
        func linesUp(with candidate: Spacing) -> Bool {
            profiles.concentration(atSpacing: candidate) >= wholeSpacingRatio * concentration
        }

        // First choice is a whole number of grid squares across the image, which may make them very slightly
        // different in width and height.
        let width = Double(profiles.x.lineCount)
        let height = Double(profiles.y.lineCount)
        let wholeSquares = Spacing(x: width / max(1, (width / spacing).rounded()),
                                   y: height / max(1, (height / spacing).rounded()))
        if isNearMeasured(wholeSquares.x), isNearMeasured(wholeSquares.y),
           abs(wholeSquares.x - wholeSquares.y) < squareTolerance * wholeSquares.x,
           linesUp(with: wholeSquares)
        {
            return (wholeSquares, true)
        }

        // Second choice is a whole number of pixels for each grid square.
        let wholePixels = Spacing(square: spacing.rounded())
        if isNearMeasured(wholePixels.x), linesUp(with: wholePixels) {
            return (wholePixels, false)
        }

        // Otherwise the map has likely been resized, and the measured spacing is the best there is.
        return (Spacing(square: spacing), false)
    }

    // MARK: Step 5: Position the lines

    /// Returns the position of the first grid line along an axis of an image.
    /// - Parameters:
    ///   - profile: Edges along the axis.
    ///   - spacing: Spacing of the grid lines in pixels.
    ///   - dividesImage: Whether the image is a whole number of grid squares in size.
    /// - Returns: Distance in pixels from the start of the axis to the first grid line.
    private static func firstLinePosition(in profile: EdgeProfile, spacing: Double, dividesImage: Bool) -> Double {
        // The edge at index `i` of the profile is between pixels `i` and `i + 1`, a pixel further along the axis.
        var position = (profile.linePosition(atSpacing: spacing) + 1).truncatingRemainder(dividingBy: spacing)
        if position < 0 {
            position += spacing
        }

        // A grid that divides the image exactly almost always starts at its edge, so assume any small difference is
        // an error in measurement.
        let distanceFromEdge = min(position, spacing - position)
        if dividesImage, distanceFromEdge < edgeAlignmentTolerance * spacing {
            return 0
        }

        return position
    }
}
