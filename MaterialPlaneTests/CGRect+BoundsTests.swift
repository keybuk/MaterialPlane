//
//  CGRect+BoundsTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/20/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct CGRectBoundsTests {
    @Test
    func `CGRect with bounds defaults to center anchor`() {
        let size = CGSize(width: 30, height: 20)
        let rect = CGRect(bounds: size)

        #expect(rect.size == size)
        #expect(rect.origin == CGPoint(x: -15, y: -10))
    }

    @Test
    func `CGRect with bounds and center`() {
        let size = CGSize(width: 30, height: 20)
        let rect = CGRect(bounds: size, anchorPoint: .center)

        #expect(rect.size == size)
        #expect(rect.origin == CGPoint(x: -15, y: -10))
    }

    @Test
    func `CGRect with bounds and bottomLeft`() {
        let size = CGSize(width: 30, height: 20)
        let rect = CGRect(bounds: size, anchorPoint: .bottomLeft)

        #expect(rect.size == size)
        #expect(rect.origin == CGPoint(x: 0, y: 0))
    }

    @Test
    func `CGRect with bounds and bottomRight`() {
        let size = CGSize(width: 30, height: 20)
        let rect = CGRect(bounds: size, anchorPoint: .bottomRight)

        #expect(rect.size == size)
        #expect(rect.origin == CGPoint(x: -30, y: 0))
    }

    @Test
    func `CGRect with bounds and topLeft`() {
        let size = CGSize(width: 30, height: 20)
        let rect = CGRect(bounds: size, anchorPoint: .topLeft)

        #expect(rect.size == size)
        #expect(rect.origin == CGPoint(x: 0, y: -20))
    }

    @Test
    func `CGRect with bounds and topRight`() {
        let size = CGSize(width: 30, height: 20)
        let rect = CGRect(bounds: size, anchorPoint: .topRight)

        #expect(rect.size == size)
        #expect(rect.origin == CGPoint(x: -30, y: -20))
    }

    @Test
    func `CGRect with bounds, origin, and center`() {
        let size = CGSize(width: 30, height: 20)
        let rect = CGRect(origin: CGPoint(x: 100, y: 200),
                          bounds: size,
                          anchorPoint: .center)

        #expect(rect.size == size)
        #expect(rect.origin == CGPoint(x: 85, y: 190))
    }

    @Test
    func `CGRect with bounds, origin, and bottomLeft`() {
        let size = CGSize(width: 30, height: 20)
        let rect = CGRect(origin: CGPoint(x: 100, y: 200),
                          bounds: size,
                          anchorPoint: .bottomLeft)

        #expect(rect.size == size)
        #expect(rect.origin == CGPoint(x: 100, y: 200))
    }
}
