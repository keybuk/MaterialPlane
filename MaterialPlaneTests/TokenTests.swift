//
//  TokenTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/22/26.
//

import AppKit
import CoreGraphics
import FifthEdition
import Foundation
import Testing
@testable import MaterialPlane

struct TokenFrameTests {
    @Test
    func `frame returns bounds of token`() {
        let token = Token(position: CGPoint(x: 150, y: 200),
                          size: .square(50))
        #expect(token.frame == CGRect(origin: CGPoint(x: 125, y: 175),
                                      size: .square(50)))
    }

    @Test
    func `frame includes rotation`() {
        let angledSide: CGFloat = 50 * 2.squareRoot()
        let token = Token(position: CGPoint(x: 150, y: 200),
                          size: .square(50),
                          rotation: .pi / 4)

        #expect(token.frame.isAlmostEqual(to: CGRect(origin: CGPoint(x: 150 - angledSide / 2, y: 200 - angledSide / 2),
                                                     size: .square(angledSide))))
    }
}
