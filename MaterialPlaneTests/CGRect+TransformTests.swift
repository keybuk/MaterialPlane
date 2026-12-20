//
//  CGRect+TransformTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/20/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct CGRectTransformTests {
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
}
