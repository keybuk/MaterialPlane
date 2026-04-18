//
//  CGPointTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 1/4/26.
//

import CoreGraphics
import Foundation
import Testing
@testable import MaterialPlane

struct CGPointGridTests {
    private static let points = [
        CGPoint(x: -100, y: -100),
        CGPoint(x: -85, y: -70),
        CGPoint(x: -55, y: -60),
        CGPoint(x: -50, y: -50),
        CGPoint(x: -20, y: -55),
        CGPoint(x: 0, y: 0),
        CGPoint(x: 20, y: 55),
        CGPoint(x: 55, y: 60),
        CGPoint(x: 85, y: 70),
        CGPoint(x: 100, y: 100),
    ]

    private static let expectedPoints = [
        CGPoint(x: -100, y: -100),
        CGPoint(x: -100, y: -50),
        CGPoint(x: -50, y: -50),
        CGPoint(x: -50, y: -50),
        CGPoint(x: 0, y: -50),
        CGPoint(x: 0, y: 0),
        CGPoint(x: 0, y: 50),
        CGPoint(x: 50, y: 50),
        CGPoint(x: 100, y: 50),
        CGPoint(x: 100, y: 100),
    ]

    @Test(arguments: zip(points, expectedPoints))
    func `snapTo(_:)`(_ point: CGPoint, expectedPoint: CGPoint) {
        #expect(point.snapTo(.square(50)) == expectedPoint)
    }

    @Test
    func `snapTo(_:) with a rectangular grid`() {
        #expect(CGPoint(x: 55, y: 65).snapTo(CGSize(width: 30, height: 40))
            == CGPoint(x: 60, y: 80))
    }
}

struct CGPointTests {
    @Test
    func `negate CGPoint`() {
        let point = CGPoint(x: 22.5, y: 20)
        #expect(-point == CGPoint(x: -point.x, y: -point.y))
    }

    @Test
    func `add CGPoint to CGPoint returns CGSize`() {
        let lhs = CGPoint(x: 10, y: 15)
        let rhs = CGPoint(x: 12.5, y: 5)
        #expect(lhs + rhs == CGSize(width: lhs.x + rhs.x, height: lhs.y + rhs.y))
    }

    @Test
    func `subtract CGPoint from CGPoint returns CGSize`() {
        let lhs = CGPoint(x: 22.5, y: 20)
        let rhs = CGPoint(x: 12.5, y: 5)
        #expect(lhs - rhs == CGSize(width: lhs.x - rhs.x, height: lhs.y - rhs.y))
    }

    @Test
    func `add CGSize to CGPoint`() {
        let point = CGPoint(x: 10, y: 15)
        let size = CGSize(width: 12.5, height: 5)
        #expect(point + size == CGPoint(x: point.x + size.width, y: point.y + size.height))

        var mutated = point
        mutated += size
        #expect(mutated == point + size)
    }

    @Test
    func `subtract CGSize from CGPoint`() {
        let point = CGPoint(x: 22.5, y: 20)
        let size = CGSize(width: 12.5, height: 5)
        #expect(point - size == CGPoint(x: point.x - size.width, y: point.y - size.height))

        var mutated = point
        mutated -= size
        #expect(mutated == point - size)
    }

    @Test
    func `mulitply CGPoint by CGSize`() {
        let point = CGPoint(x: 10, y: 15)
        let size = CGSize(width: 2.5, height: 5)
        #expect(point * size == CGPoint(x: point.x * size.width, y: point.y * size.height))

        var mutated = point
        mutated *= size
        #expect(mutated == point * size)
    }

    @Test
    func `divide CGPoint by CGSize`() {
        let point = CGPoint(x: 10, y: 15)
        let size = CGSize(width: 2.5, height: 5)
        #expect(point / size == CGPoint(x: point.x / size.width, y: point.y / size.height))

        var mutated = point
        mutated /= size
        #expect(mutated == point / size)
    }

    @Test
    func `rounded(_:)`() {
        #expect(CGPoint(x: 22.5, y: 15).rounded(.awayFromZero) == CGPoint(x: 23, y: 15))
    }

    @Test
    func `rounded(toMultipleOf:)`() {
        #expect(CGPoint(x: 22.5, y: 15).rounded(toMultipleOf: CGSize.square(5)) == CGPoint(x: 25, y: 15))
    }

    @Test
    func `rounded(toMultipleOf:rule:)`() {
        #expect(CGPoint(x: 22.5, y: 15)
            .rounded(toMultipleOf: CGSize.square(5), rule: .towardZero) == CGPoint(x: 20, y: 15))
    }

    @Test
    func `truncatingRemainder(dividingBy:) with CGSize`() {
        let point = CGPoint(x: 22.5, y: 15)
        let size = CGSize(width: 5, height: 10)
        #expect(point.truncatingRemainder(dividingBy: size) == CGSize(
            width: point.x.truncatingRemainder(dividingBy: size.width),
            height: point.y.truncatingRemainder(dividingBy: size.height),
        ))
    }

    @Test
    func `diagonal(_:)`() {
        let point: CGPoint = .diagonal(25)
        #expect(point == CGPoint(x: 25, y: 25))
    }

    @Test
    func `isAlmostEqual(to:)`() {
        #expect(CGPoint(x: 15, y: 10).isAlmostEqual(to: CGPoint(x: 15, y: 10)))
    }

    @Test
    func `isAlmostEqual(to:tolerance:)`() {
        #expect(CGPoint(x: 15, y: 10).isAlmostEqual(to: CGPoint(x: 15.01, y: 10.01), tolerance: 0.1))
    }

    @Test
    func `isFinite on finite`() {
        #expect(CGPoint(x: 100, y: 150).isFinite == true)
    }

    @Test
    func `isFinite on infinite`() {
        #expect(CGPoint(x: CGFloat.infinity, y: 150).isFinite == false)
        #expect(CGPoint(x: 100, y: CGFloat.infinity).isFinite == false)
        #expect(CGPoint(x: CGFloat.infinity, y: CGFloat.infinity).isFinite == false)
    }

    @Test
    func `isFinite on NaN`() {
        #expect(CGPoint(x: CGFloat.nan, y: 150).isFinite == false)
        #expect(CGPoint(x: 100, y: CGFloat.nan).isFinite == false)
        #expect(CGPoint(x: CGFloat.nan, y: CGFloat.nan).isFinite == false)
    }
}
