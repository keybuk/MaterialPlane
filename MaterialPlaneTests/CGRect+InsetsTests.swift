//
//  CGRect+InsetsTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/20/26.
//

import AppKit
import Foundation
import Testing
@testable import MaterialPlane

struct CGRectInsetsTests {
    @Test
    func `insetBy(_:)`() {
        let rect = CGRect(x: -50, y: -50, width: 100, height: 100)
        let insets = NSEdgeInsets(top: 5, left: 10, bottom: 15, right: 20)

        #expect(rect.insetBy(insets) == CGRect(x: -40, y: -35, width: 70, height: 80))
    }
}
