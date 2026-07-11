//
//  CGSizeTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 1/4/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct CGSizeTests {
    @Test
    func `negate CGSize`() {
        let size = CGSize(width: 22.5, height: 20)
        #expect(-size == CGSize(width: -size.width, height: -size.height))
    }

    @Test
    func `add CGSize to CGSize`() {
        let lhs = CGSize(width: 10, height: 15)
        let rhs = CGSize(width: 12.5, height: 5)
        #expect(lhs + rhs == CGSize(width: lhs.width + rhs.width, height: lhs.height + rhs.height))

        var size = lhs
        size += rhs
        #expect(size == lhs + rhs)
    }

    @Test
    func `subtract CGSize from CGSize`() {
        let lhs = CGSize(width: 22.5, height: 20)
        let rhs = CGSize(width: 12.5, height: 5)
        #expect(lhs - rhs == CGSize(width: lhs.width - rhs.width, height: lhs.height - rhs.height))

        var size = lhs
        size -= rhs
        #expect(size == lhs - rhs)
    }

    @Test
    func `multiply CGSize by CGSize`() {
        let lhs = CGSize(width: 10, height: 15)
        let rhs = CGSize(width: 2.5, height: 5)
        #expect(lhs * rhs == CGSize(width: lhs.width * rhs.width, height: lhs.height * rhs.height))

        var size = lhs
        size *= rhs
        #expect(size == lhs * rhs)
    }

    @Test
    func `divide CGSize by CGSize`() {
        let lhs = CGSize(width: 10, height: 15)
        let rhs = CGSize(width: 2.5, height: 5)
        #expect(lhs / rhs == CGSize(width: lhs.width / rhs.width, height: lhs.height / rhs.height))

        var size = lhs
        size /= rhs
        #expect(size == lhs / rhs)
    }

    @Test
    func `truncatingRemainder(dividingBy:) with CGSize`() {
        let size = CGSize(width: 22.5, height: 15)
        let divisor = CGSize(width: 5, height: 10)
        #expect(size.truncatingRemainder(dividingBy: divisor) == CGSize(
            width: size.width.truncatingRemainder(dividingBy: divisor.width),
            height: size.height.truncatingRemainder(dividingBy: divisor.height),
        ))
    }

    @Test
    func `multiply CGSize by CGFloat`() {
        let size = CGSize(width: 10, height: 15)
        let multiplier: CGFloat = 2.5
        #expect(size * multiplier == CGSize(width: size.width * multiplier, height: size.height * multiplier))

        var mutated = size
        mutated *= multiplier
        #expect(mutated == size * multiplier)
    }

    @Test
    func `divide CGSize by CGFloat`() {
        let size = CGSize(width: 22.5, height: 20)
        let divisor = 2.5
        #expect(size / divisor == CGSize(width: size.width / divisor, height: size.height / divisor))

        var mutated = size
        mutated /= divisor
        #expect(mutated == size / divisor)
    }

    @Test
    func `rounded(_:)`() {
        #expect(CGSize(width: 22.5, height: 15).rounded(.awayFromZero) == CGSize(width: 23, height: 15))
    }

    @Test
    func `rounded(toMultipleOf:)`() {
        #expect(CGSize(width: 22.5, height: 15)
            .rounded(toMultipleOf: CGSize.square(5)) == CGSize(width: 25, height: 15))
    }

    @Test
    func `rounded(toMultipleOf:rule:)`() {
        #expect(CGSize(width: 22.5, height: 15)
            .rounded(toMultipleOf: CGSize.square(5), rule: .towardZero) == CGSize(width: 20, height: 15))
    }

    @Test
    func `truncatingRemainder(dividingBy:) with CGFloat`() {
        let size = CGSize(width: 22.5, height: 20)
        let divisor: CGFloat = 5
        #expect(size.truncatingRemainder(dividingBy: divisor) == CGSize(
            width: size.width.truncatingRemainder(dividingBy: divisor),
            height: size.height.truncatingRemainder(dividingBy: divisor),
        ))
    }

    @Test
    func `CGSize.square(_:)`() {
        let size: CGSize = .square(20)
        #expect(size == CGSize(width: 20, height: 20))
    }

    @Test
    func `min returns its minimum dimension`() {
        let size = CGSize(width: 22.5, height: 20)
        #expect(size.min == min(size.width, size.height))
    }

    @Test
    func `max returns its maximum dimension`() {
        let size = CGSize(width: 22.5, height: 20)
        #expect(size.max == max(size.width, size.height))
    }

    @Test
    func `minMagnitude returns its minimum dimension magnitude`() {
        let size = CGSize(width: 22.5, height: -20)
        #expect(size.minMagnitude == min(abs(size.width), abs(size.height)))
    }

    @Test
    func `maxMagnitude returns its maximum dimension magnitude`() {
        let size = CGSize(width: 22.5, height: -20)
        #expect(size.maxMagnitude == max(abs(size.width), abs(size.height)))
    }

    @Test
    func `constrainedToSquare retains direction`() {
        #expect(CGSize(width: 22.5, height: 20).constrainedToSquare == CGSize(width: 20, height: 20))
        #expect(CGSize(width: 22.5, height: -20).constrainedToSquare == CGSize(width: 20, height: -20))
        #expect(CGSize(width: -22.5, height: 20).constrainedToSquare == CGSize(width: -20, height: 20))
        #expect(CGSize(width: -22.5, height: -20).constrainedToSquare == CGSize(width: -20, height: -20))
    }

    @Test
    func `expandedToSquare retains direction`() {
        #expect(CGSize(width: 22.5, height: 20).expandedToSquare == CGSize(width: 22.5, height: 22.5))
        #expect(CGSize(width: 22.5, height: -20).expandedToSquare == CGSize(width: 22.5, height: -22.5))
        #expect(CGSize(width: -22.5, height: 20).expandedToSquare == CGSize(width: -22.5, height: 22.5))
        #expect(CGSize(width: -22.5, height: -20).expandedToSquare == CGSize(width: -22.5, height: -22.5))
    }

    @Test
    func `abs(_:) with CGSize`() {
        let size = CGSize(width: -22.5, height: -20)
        #expect(abs(size) == CGSize(width: abs(size.width), height: abs(size.height)))
    }

    @Test
    func `isAlmostEqual(to:)`() {
        #expect(CGSize(width: 15, height: 10)
            .isAlmostEqual(to: CGSize(width: 15, height: 10)) == true)
    }

    @Test
    func `isAlmostEqual(to:tolerance:)`() {
        #expect(CGSize(width: 15, height: 10)
            .isAlmostEqual(to: CGSize(width: 15.01, height: 10.01), tolerance: 0.1) == true)
    }

    @Test
    func `isFinite on finite`() {
        #expect(CGSize(width: 100, height: 150).isFinite == true)
    }

    @Test
    func `isFinite on infinite`() {
        #expect(CGSize(width: .infinity, height: 150).isFinite == false)
        #expect(CGSize(width: 100, height: .infinity).isFinite == false)
        #expect(CGSize(width: .infinity, height: .infinity).isFinite == false)
    }

    @Test
    func `isFinite on NaN`() {
        #expect(CGSize(width: .nan, height: 150).isFinite == false)
        #expect(CGSize(width: 100, height: .nan).isFinite == false)
        #expect(CGSize(width: .nan, height: .nan).isFinite == false)
    }
}
