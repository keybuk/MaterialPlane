//
//  CGSize+SquareTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/20/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct CGSizeSquareTests {
    @Test
    func `CGSize.square(_:)`() {
        let size: CGSize = .square(20)
        #expect(size == CGSize(width: 20, height: 20))
    }

    @Test
    func `constrainedToSquare retains direction`() {
        #expect(CGSize(width: 22.5, height: 20).constrainedToSquare == CGSize(width: 20, height: 20))
        #expect(CGSize(width: 22.5, height: -20).constrainedToSquare == CGSize(width: 20, height: -20))
        #expect(CGSize(width: -22.5, height: 20).constrainedToSquare == CGSize(width: -20, height: 20))
        #expect(CGSize(width: -22.5, height: -20).constrainedToSquare == CGSize(width: -20, height: -20))
    }
}
