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
    @Test("CGSizes can be negated")
    func negate() {
        let size = CGSize(width: 22.5, height: 20)
        #expect(-size == CGSize(width: -size.width, height: -size.height))
    }

    @Test("CGSizes can be added")
    func add() {
        let lhs = CGSize(width: 10, height: 15)
        let rhs = CGSize(width: 12.5, height: 5)
        #expect(lhs + rhs == CGSize(width: lhs.width + rhs.width, height: lhs.height + rhs.height))

        var size = lhs
        size += rhs
        #expect(size == lhs + rhs)
    }

    @Test("CGSizes can be subtracted")
    func subtract() {
        let lhs = CGSize(width: 22.5, height: 20)
        let rhs = CGSize(width: 12.5, height: 5)
        #expect(lhs - rhs == CGSize(width: lhs.width - rhs.width, height: lhs.height - rhs.height))

        var size = lhs
        size -= rhs
        #expect(size == lhs - rhs)
    }

    @Test("CGSizes can be multiplied")
    func multiply() {
        let lhs = CGSize(width: 10, height: 15)
        let rhs = CGSize(width: 2.5, height: 5)
        #expect(lhs * rhs == CGSize(width: lhs.width * rhs.width, height: lhs.height * rhs.height))

        var size = lhs
        size *= rhs
        #expect(size == lhs * rhs)
    }

    @Test("CGSizes can be divided")
    func divide() {
        let lhs = CGSize(width: 10, height: 15)
        let rhs = CGSize(width: 2.5, height: 5)
        #expect(lhs / rhs == CGSize(width: lhs.width / rhs.width, height: lhs.height / rhs.height))

        var size = lhs
        size /= rhs
        #expect(size == lhs / rhs)
    }

    @Test("CGSizes can be remaindered")
    func truncatingRemainder() {
        let size = CGSize(width: 22.5, height: 15)
        let divisor = CGSize(width: 5, height: 10)
        #expect(size.truncatingRemainder(dividingBy: divisor) == CGSize(
            width: size.width.truncatingRemainder(dividingBy: divisor.width),
            height: size.height.truncatingRemainder(dividingBy: divisor.height),
        ))
    }

    @Test("CGSize can be multiplied by CGFloat")
    func multiplyFloat() {
        let size = CGSize(width: 10, height: 15)
        let multiplier: CGFloat = 2.5
        #expect(size * multiplier == CGSize(width: size.width * multiplier, height: size.height * multiplier))

        var mutated = size
        mutated *= multiplier
        #expect(mutated == size * multiplier)
    }

    @Test("CGSize can be divided by CGFloat")
    func divideFloat() {
        let size = CGSize(width: 22.5, height: 20)
        let divisor = 2.5
        #expect(size / divisor == CGSize(width: size.width / divisor, height: size.height / divisor))

        var mutated = size
        mutated /= divisor
        #expect(mutated == size / divisor)
    }

    @Test("CGSize can be remaindered by CGFloat")
    func truncatingRemainderFloat() {
        let size = CGSize(width: 22.5, height: 20)
        let divisor: CGFloat = 5
        #expect(size.truncatingRemainder(dividingBy: divisor) == CGSize(
            width: size.width.truncatingRemainder(dividingBy: divisor),
            height: size.height.truncatingRemainder(dividingBy: divisor),
        ))
    }

    @Test("CGSize can be created as a square")
    func square() {
        let size: CGSize = .square(20)
        #expect(size == CGSize(width: 20, height: 20))
    }

    @Test("CGSize can return its minimum dimension")
    func minSize() {
        let size = CGSize(width: 22.5, height: 20)
        #expect(size.min == min(size.width, size.height))
    }

    @Test("CGSize can return its maximum dimension")
    func maxSize() {
        let size = CGSize(width: 22.5, height: 20)
        #expect(size.max == max(size.width, size.height))
    }

    @Test("CGSize can return its minimum dimension magnitude")
    func minMagnitude() {
        let size = CGSize(width: 22.5, height: -20)
        #expect(size.minMagnitude == min(abs(size.width), abs(size.height)))
    }

    @Test("CGSize can return its maximum dimension magnitude")
    func maxMagnitude() {
        let size = CGSize(width: 22.5, height: -20)
        #expect(size.maxMagnitude == max(abs(size.width), abs(size.height)))
    }

    @Test("CGSize can be constrained to a square, retaining direction")
    func constrainedToSquare() {
        #expect(CGSize(width: 22.5, height: 20).constrainedToSquare == CGSize(width: 20, height: 20))
        #expect(CGSize(width: 22.5, height: -20).constrainedToSquare == CGSize(width: 20, height: -20))
        #expect(CGSize(width: -22.5, height: 20).constrainedToSquare == CGSize(width: -20, height: 20))
        #expect(CGSize(width: -22.5, height: -20).constrainedToSquare == CGSize(width: -20, height: -20))
    }

    @Test("CGSize can be used with abs()")
    func magnitude() {
        let size = CGSize(width: -22.5, height: -20)
        #expect(abs(size) == CGSize(width: abs(size.width), height: abs(size.height)))
    }

    @Test("CGSize almost equal")
    func almostEqual() {
        #expect(CGSize(width: 15, height: 10)
            .isAlmostEqual(to: CGSize(width: 15, height: 10)) == true)
    }

    @Test("CGSize almost equal with a tolerance")
    func almostEqualWithTolerance() {
        #expect(CGSize(width: 15, height: 10)
            .isAlmostEqual(to: CGSize(width: 15.01, height: 10.01), tolerance: 0.1) == true)
    }
}
