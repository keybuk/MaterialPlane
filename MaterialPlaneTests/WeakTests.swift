//
//  WeakTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/20/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct WeakTests {
    @Test
    func `init sets value`() {
        let value = NSObject()
        let weak = Weak(value)
        #expect(weak.value === value)
    }

    @Test
    func `value becomes nil when original is deallocated`() {
        let weak = Weak(NSObject())
        #expect(weak.value == nil)
    }
}
