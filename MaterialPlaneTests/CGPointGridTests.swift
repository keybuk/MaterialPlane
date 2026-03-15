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
    @Test
    func `snapTo(_:) the grid`() {
        #expect(CGPoint(x: 55, y: 60).snapTo(.square(50))
            == CGPoint(x: 50, y: 50))
    }

    @Test
    func `snapTo(_:) moves towards zero`() {
        #expect(CGPoint(x: -105, y: -120).snapTo(.square(50))
            == CGPoint(x: -100, y: -100))
    }

    @Test
    func `snapTo(_:) with a rectangular grid`() {
        #expect(CGPoint(x: 55, y: 65).snapTo(CGSize(width: 30, height: 40))
            == CGPoint(x: 60, y: 80))
    }

    @Test
    func `snapTo(_:) returns same point when already snapped`() {
        #expect(CGPoint(x: 100, y: -100).snapTo(.square(50))
            == CGPoint(x: 100, y: -100))
    }

    @Test
    func `snapTo(_:) returns zero for zero point`() {
        #expect(CGPoint.zero.snapTo(.square(50)) == CGPoint.zero)
    }
}
