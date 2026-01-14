//
//  SKNodeGridTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 1/13/26.
//

import SpriteKit
import Testing
@testable import MaterialPlane

struct SKNodeGridTests {
    @Test("Snap a point to the grid")
    func snapToGrid() {
        let scene = SKNode()
        #expect(scene.snap(CGPoint(x: 55, y: 60), to: .square(50))
            == CGPoint(x: 50, y: 50))
    }

    @Test("Snapping a point moves towards zero")
    func snapToGridTowardsZero() {
        let scene = SKNode()
        #expect(scene.snap(CGPoint(x: -105, y: -120), to: .square(50))
            == CGPoint(x: -100, y: -100))
    }

    @Test("Snap a point with a rectangular grid")
    func snapToRectangleGrid() {
        let scene = SKNode()
        #expect(scene.snap(CGPoint(x: 55, y: 65), to: CGSize(width: 30, height: 40))
            == CGPoint(x: 60, y: 80))
    }

    @Test("Snap returns same point when already snapped")
    func snapSnappedToGrid() {
        let scene = SKNode()
        #expect(scene.snap(CGPoint(x: 100, y: -100), to: .square(50))
            == CGPoint(x: 100, y: -100))
    }

    @Test("Snap returns zero for zero point")
    func snapZeroToGrid() {
        let scene = SKNode()
        #expect(scene.snap(CGPoint.zero, to: .square(50)) == CGPoint.zero)
    }
}
