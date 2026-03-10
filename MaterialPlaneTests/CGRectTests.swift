//
//  CGRectTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 1/4/26.
//

import AppKit
import Foundation
import Testing
@testable import MaterialPlane

struct CGRectTests {
    @Test
    func `CGRect initialized with bounds defaults to center anchor`() {
        let size = CGSize(width: 30, height: 20)
        let rect = CGRect(bounds: size)

        #expect(rect.size == size)
        #expect(rect.origin == CGPoint(x: -15, y: -10))
    }

    @Test
    func `CGRect initialized with bounds and center`() {
        let size = CGSize(width: 30, height: 20)
        let rect = CGRect(bounds: size, anchorPoint: .center)

        #expect(rect.size == size)
        #expect(rect.origin == CGPoint(x: -15, y: -10))
    }

    @Test
    func `CGRect initialized with bounds and bottomLeft`() {
        let size = CGSize(width: 30, height: 20)
        let rect = CGRect(bounds: size, anchorPoint: .bottomLeft)

        #expect(rect.size == size)
        #expect(rect.origin == CGPoint(x: 0, y: 0))
    }

    @Test
    func `CGRect initialized with bounds and bottomRight`() {
        let size = CGSize(width: 30, height: 20)
        let rect = CGRect(bounds: size, anchorPoint: .bottomRight)

        #expect(rect.size == size)
        #expect(rect.origin == CGPoint(x: -30, y: 0))
    }

    @Test
    func `CGRect initialized with bounds and topLeft`() {
        let size = CGSize(width: 30, height: 20)
        let rect = CGRect(bounds: size, anchorPoint: .topLeft)

        #expect(rect.size == size)
        #expect(rect.origin == CGPoint(x: 0, y: -20))
    }

    @Test
    func `CGRect initialized with bounds and topRight`() {
        let size = CGSize(width: 30, height: 20)
        let rect = CGRect(bounds: size, anchorPoint: .topRight)

        #expect(rect.size == size)
        #expect(rect.origin == CGPoint(x: -30, y: -20))
    }

    @Test
    func `CGRect initialized with bounds, origin, and center`() {
        let size = CGSize(width: 30, height: 20)
        let rect = CGRect(bounds: size,
                          origin: CGPoint(x: 100, y: 200),
                          anchorPoint: .center)

        #expect(rect.size == size)
        #expect(rect.origin == CGPoint(x: 85, y: 190))
    }

    @Test
    func `CGRect initialized with bounds, origin, and bottomLeft`() {
        let size = CGSize(width: 30, height: 20)
        let rect = CGRect(bounds: size,
                          origin: CGPoint(x: 100, y: 200),
                          anchorPoint: .bottomLeft)

        #expect(rect.size == size)
        #expect(rect.origin == CGPoint(x: 100, y: 200))
    }

    @Test
    func `CGRect can be inset`() {
        let rect = CGRect(x: -50, y: -50, width: 100, height: 100)
        let insets = NSDirectionalEdgeInsets(top: 5, leading: 10, bottom: 15, trailing: 20)

        #expect(rect.insetBy(insets) == CGRect(x: -40, y: -35, width: 70, height: 80))
    }

    @Test
    func `CGRect almost equal`() {
        #expect(CGRect(origin: CGPoint(x: 10, y: 5),
                       size: CGSize(width: 15, height: 10))
                .isAlmostEqual(to: CGRect(origin: CGPoint(x: 10, y: 5),
                                          size: CGSize(width: 15, height: 10))) == true)
    }

    @Test
    func `CGRect almost equal with a tolerance`() {
        #expect(CGRect(origin: CGPoint(x: 10, y: 5),
                       size: CGSize(width: 15, height: 10))
                .isAlmostEqual(to: CGRect(origin: CGPoint(x: 10.01, y: 5.01),
                                          size: CGSize(width: 15.01, height: 10.01)),
                               tolerance: 0.1) == true)
    }

    @Test
    func `CGRect can be rotated`() {
        let angledSide: CGFloat = 20 * 2.squareRoot()
        #expect(CGRect(bounds: .square(20))
            .rotated(by: .pi / 4)
            .isAlmostEqual(to: CGRect(origin: CGPoint(x: -angledSide / 2, y: -angledSide / 2),
                                      size: .square(angledSide))))
    }

    @Test
    func `CGRect with origin can be rotated`() {
        let angledSide: CGFloat = 20 * 2.squareRoot()
        #expect(CGRect(bounds: .square(20),
                       origin: CGPoint(x: 100, y: 150))
                .rotated(by: .pi / 4)
                .isAlmostEqual(to: CGRect(origin: CGPoint(x: 100 - angledSide / 2, y: 150 - angledSide / 2),
                                          size: .square(angledSide))))
    }
}
