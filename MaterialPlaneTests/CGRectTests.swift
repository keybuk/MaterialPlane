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

struct CGRectGridTests {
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

    private static let expectedCenters = [
        CGPoint(x: -125, y: -125),
        CGPoint(x: -75, y: -75),
        CGPoint(x: -75, y: -75),
        CGPoint(x: -75, y: -75),
        CGPoint(x: -25, y: -75),
        CGPoint(x: -25, y: -25),
        CGPoint(x: 25, y: 75),
        CGPoint(x: 75, y: 75),
        CGPoint(x: 75, y: 75),
        CGPoint(x: 125, y: 125),
    ]

    private static let expectedIntersections = [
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

    @Test(arguments: zip(points, expectedCenters))
    func `snapTo(_:) for grid sized rect`(_ point: CGPoint, expectedPoint: CGPoint) {
        #expect(CGRect(origin: point, bounds: .square(50)).snapTo(.square(50)) == expectedPoint)
    }

    @Test(arguments: zip(points, expectedIntersections))
    func `snapTo(_:) for double sized rect`(_ point: CGPoint, expectedPoint: CGPoint) {
        #expect(CGRect(origin: point, bounds: .square(100)).snapTo(.square(50)) == expectedPoint)
    }

    @Test(arguments: zip(points, expectedCenters))
    func `snapTo(_:) rounds up rect`(_ point: CGPoint, expectedPoint: CGPoint) {
        #expect(CGRect(origin: point, bounds: .square(25)).snapTo(.square(50)) == expectedPoint)
    }

    @Test(arguments: zip(points, expectedIntersections))
    func `snapTo(_:) with zero size rect`(_ point: CGPoint, expectedPoint: CGPoint) {
        #expect(CGRect(origin: point, bounds: .zero).snapTo(.square(50)) == expectedPoint)
    }

    @Test
    func `snapTo(_:) with a rectangular grid and grid sized rect`() {
        #expect(CGRect(origin: CGPoint(x: 55, y: 65), bounds: CGSize(width: 30, height: 40))
            .snapTo(CGSize(width: 30, height: 40)) == CGPoint(x: 45, y: 60))
    }

    @Test
    func `snapTo(_:) with a rectangular grid and double sized rect`() {
        #expect(CGRect(origin: CGPoint(x: 55, y: 65), bounds: CGSize(width: 60, height: 80))
            .snapTo(CGSize(width: 30, height: 40)) == CGPoint(x: 60, y: 80))
    }
}

struct CGRectTests {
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

    @Test
    func `insetBy(_:)`() {
        let rect = CGRect(x: -50, y: -50, width: 100, height: 100)
        let insets = NSEdgeInsets(top: 5, left: 10, bottom: 15, right: 20)

        #expect(rect.insetBy(insets) == CGRect(x: -40, y: -35, width: 70, height: 80))
    }

    @Test
    func `isAlmostEqual(to:)`() {
        #expect(CGRect(origin: CGPoint(x: 10, y: 5),
                       size: CGSize(width: 15, height: 10))
                .isAlmostEqual(to: CGRect(origin: CGPoint(x: 10, y: 5),
                                          size: CGSize(width: 15, height: 10))) == true)
    }

    @Test
    func `isAlmostEqual(to:tolerance:)`() {
        #expect(CGRect(origin: CGPoint(x: 10, y: 5),
                       size: CGSize(width: 15, height: 10))
                .isAlmostEqual(to: CGRect(origin: CGPoint(x: 10.01, y: 5.01),
                                          size: CGSize(width: 15.01, height: 10.01)),
                               tolerance: 0.1) == true)
    }

    @Test
    func `rotated(by:)`() {
        let angledSide: CGFloat = 20 * 2.squareRoot()
        #expect(CGRect(bounds: .square(20))
            .rotated(by: .pi / 4)
            .isAlmostEqual(to: CGRect(origin: CGPoint(x: -angledSide / 2, y: -angledSide / 2),
                                      size: .square(angledSide))))
    }

    @Test
    func `rotated(by:) with origin`() {
        let angledSide: CGFloat = 20 * 2.squareRoot()
        #expect(CGRect(origin: CGPoint(x: 100, y: 150),
                       bounds: .square(20))
                .rotated(by: .pi / 4)
                .isAlmostEqual(to: CGRect(origin: CGPoint(x: 100 - angledSide / 2, y: 150 - angledSide / 2),
                                          size: .square(angledSide))))
    }

    @Test
    func `isFinite on finite`() {
        #expect(CGRect(origin: CGPoint(x: 100, y: 200),
                       size: CGSize(width: 100, height: 150)).isFinite == true)
    }

    @Test
    func `isFinite on infinite`() {
        #expect(CGRect(origin: CGPoint(x: CGFloat.infinity, y: CGFloat.infinity),
                       size: CGSize(width: 100, height: 150)).isFinite == false)
        #expect(CGRect(origin: CGPoint(x: 100, y: 200),
                       size: CGSize(width: CGFloat.infinity, height: CGFloat.infinity)).isFinite == false)
        #expect(CGRect(origin: CGPoint(x: CGFloat.infinity, y: CGFloat.infinity),
                       size: CGSize(width: CGFloat.infinity, height: CGFloat.infinity)).isFinite == false)
    }

    @Test
    func `isFinite on NaN`() {
        #expect(CGRect(origin: CGPoint(x: CGFloat.nan, y: CGFloat.nan),
                       size: CGSize(width: 100, height: 150)).isFinite == false)
        #expect(CGRect(origin: CGPoint(x: 100, y: 200),
                       size: CGSize(width: CGFloat.nan, height: CGFloat.nan)).isFinite == false)
        #expect(CGRect(origin: CGPoint(x: CGFloat.nan, y: CGFloat.nan),
                       size: CGSize(width: CGFloat.nan, height: CGFloat.nan)).isFinite == false)
    }
}
