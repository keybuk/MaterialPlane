//
//  CGRectTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 1/4/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct CGRectTests {
    @Test("CGRect initialized with bounds defaults to center anchor")
    func boundsAnchorPoint() {
        let size = CGSize(width: 30, height: 20)
        let rect = CGRect(bounds: size)

        #expect(rect.size == size)
        #expect(rect.origin == CGPoint(x: -15, y: -10))
    }

    @Test("CGRect initialized with bounds and center")
    func boundsCenter() {
        let size = CGSize(width: 30, height: 20)
        let rect = CGRect(bounds: size, anchorPoint: .center)

        #expect(rect.size == size)
        #expect(rect.origin == CGPoint(x: -15, y: -10))
    }

    @Test("CGRect initialized with bounds and bottomLeft")
    func boundsBottomLeft() {
        let size = CGSize(width: 30, height: 20)
        let rect = CGRect(bounds: size, anchorPoint: .bottomLeft)

        #expect(rect.size == size)
        #expect(rect.origin == CGPoint(x: 0, y: 0))
    }

    @Test("CGRect initialized with bounds and bottomRight")
    func boundsBottomRight() {
        let size = CGSize(width: 30, height: 20)
        let rect = CGRect(bounds: size, anchorPoint: .bottomRight)

        #expect(rect.size == size)
        #expect(rect.origin == CGPoint(x: -30, y: 0))
    }

    @Test("CGRect initialized with bounds and topLeft")
    func boundsTopLeft() {
        let size = CGSize(width: 30, height: 20)
        let rect = CGRect(bounds: size, anchorPoint: .topLeft)

        #expect(rect.size == size)
        #expect(rect.origin == CGPoint(x: 0, y: -20))
    }

    @Test("CGRect initialized with bounds and topRight")
    func boundsTopRight() {
        let size = CGSize(width: 30, height: 20)
        let rect = CGRect(bounds: size, anchorPoint: .topRight)

        #expect(rect.size == size)
        #expect(rect.origin == CGPoint(x: -30, y: -20))
    }
}
