//
//  CGPointTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 1/4/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct CGPointTests {
    @Test
    func `CGPoints can be negated`() {
        let point = CGPoint(x: 22.5, y: 20)
        #expect(-point == CGPoint(x: -point.x, y: -point.y))
    }

    @Test
    func `CGPoints can be added to return a CGSize`() {
        let lhs = CGPoint(x: 10, y: 15)
        let rhs = CGPoint(x: 12.5, y: 5)
        #expect(lhs + rhs == CGSize(width: lhs.x + rhs.x, height: lhs.y + rhs.y))
    }

    @Test
    func `CGPoints can be subtracted to return a CGSize`() {
        let lhs = CGPoint(x: 22.5, y: 20)
        let rhs = CGPoint(x: 12.5, y: 5)
        #expect(lhs - rhs == CGSize(width: lhs.x - rhs.x, height: lhs.y - rhs.y))
    }

    @Test
    func `CGPoint can have a CGSize added`() {
        let point = CGPoint(x: 10, y: 15)
        let size = CGSize(width: 12.5, height: 5)
        #expect(point + size == CGPoint(x: point.x + size.width, y: point.y + size.height))

        var mutated = point
        mutated += size
        #expect(mutated == point + size)
    }

    @Test
    func `CGPoints can have a CGSize subtracted`() {
        let point = CGPoint(x: 22.5, y: 20)
        let size = CGSize(width: 12.5, height: 5)
        #expect(point - size == CGPoint(x: point.x - size.width, y: point.y - size.height))

        var mutated = point
        mutated -= size
        #expect(mutated == point - size)
    }

    @Test
    func `CGPoint can be multiplied by a CGSize`() {
        let point = CGPoint(x: 10, y: 15)
        let size = CGSize(width: 2.5, height: 5)
        #expect(point * size == CGPoint(x: point.x * size.width, y: point.y * size.height))

        var mutated = point
        mutated *= size
        #expect(mutated == point * size)
    }

    @Test
    func `CGPoint can be divided by a CGSize`() {
        let point = CGPoint(x: 10, y: 15)
        let size = CGSize(width: 2.5, height: 5)
        #expect(point / size == CGPoint(x: point.x / size.width, y: point.y / size.height))

        var mutated = point
        mutated /= size
        #expect(mutated == point / size)
    }

    @Test
    func `CGPoint can be remaindered by a CGSize`() {
        let point = CGPoint(x: 22.5, y: 15)
        let size = CGSize(width: 5, height: 10)
        #expect(point.truncatingRemainder(dividingBy: size) == CGSize(
            width: point.x.truncatingRemainder(dividingBy: size.width),
            height: point.y.truncatingRemainder(dividingBy: size.height),
        ))
    }

    @Test
    func `CGPoint can be created as a diagonal`() {
        let point: CGPoint = .diagonal(25)
        #expect(point == CGPoint(x: 25, y: 25))
    }

    @Test
    func `CGPoint almost equal`() {
        #expect(CGPoint(x: 15, y: 10).isAlmostEqual(to: CGPoint(x: 15, y: 10)))
    }

    @Test
    func `CGPoint almost equal with a tolerance`() {
        #expect(CGPoint(x: 15, y: 10).isAlmostEqual(to: CGPoint(x: 15.01, y: 10.01), tolerance: 0.1))
    }
}
