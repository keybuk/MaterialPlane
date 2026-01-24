//
//  CGPointGridTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 1/13/26.
//

import SpriteKit
import Testing
@testable import MaterialPlane

struct CGPointGridTests {
    @Test("Snap a point to the grid")
    func snapToGrid() {
        #expect(CGPoint(x: 55, y: 60).snapTo(.square(50))
            == CGPoint(x: 50, y: 50))
    }

    @Test("Snapping a point moves towards zero")
    func snapToGridTowardsZero() {
        #expect(CGPoint(x: -105, y: -120).snapTo(.square(50))
            == CGPoint(x: -100, y: -100))
    }

    @Test("Snap a point with a rectangular grid")
    func snapToRectangleGrid() {
        #expect(CGPoint(x: 55, y: 65).snapTo(CGSize(width: 30, height: 40))
            == CGPoint(x: 60, y: 80))
    }

    @Test("Snap returns same point when already snapped")
    func snapSnappedToGrid() {
        #expect(CGPoint(x: 100, y: -100).snapTo(.square(50))
            == CGPoint(x: 100, y: -100))
    }

    @Test("Snap returns zero for zero point")
    func snapZeroToGrid() {
        #expect(CGPoint.zero.snapTo(.square(50)) == CGPoint.zero)
    }
}
