//
//  NSEdgeInsets+CenterTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/20/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct NSEdgeInsetsCenterTests {
    @Test
    func `zero returns zero insets`() {
        let insets = NSEdgeInsets.zero
        #expect(insets.centered == NSEdgeInsets(top: 0, left: 0, bottom: 0, right: 0))
    }

    @Test
    func `centered returns center position`() {
        let insets = NSEdgeInsets(top: 5, left: 10, bottom: 15, right: 20)
        #expect(insets.centered == NSEdgeInsets(top: 15, left: 20, bottom: 15, right: 20))
    }
}
