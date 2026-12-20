//
//  NSEdgeInsets+EquatableTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/20/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct NSEdgeInsetsEquatableTests {
    @Test
    func `NSEdgeInsets equal`() {
        let lhs = NSEdgeInsets(top: 5, left: 10, bottom: 15, right: 20)
        let rhs = NSEdgeInsets(top: 5, left: 10, bottom: 15, right: 20)
        #expect(lhs == rhs)
    }

    @Test
    func `NSEdgeInsets not equal`() {
        let lhs = NSEdgeInsets(top: 5, left: 10, bottom: 15, right: 20)
        let rhs = NSEdgeInsets(top: 10, left: 5, bottom: 20, right: 15)
        #expect(lhs != rhs)
    }
}
