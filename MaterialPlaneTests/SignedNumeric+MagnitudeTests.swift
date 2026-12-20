//
//  SignedNumeric+MagnitudeTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/20/26.
//

import Testing
@testable import MaterialPlane

struct LowestMagnitudeTests {
    @Test
    func `limitedTo(_:) returns self if greater in magnitude`() {
        #expect(15.limitedTo(20) == 15)
    }

    @Test
    func `limitedTo(_:) returns parameter if greater in magnitude`() {
        #expect(15.limitedTo(5) == 5)
    }

    @Test
    func `limitedTo(_:) returns negative self if lower in magnitude`() {
        #expect(-15.limitedTo(-20) == -15)
    }

    @Test
    func `limitedTo(_:) returns negative parameter if lower in magnitude`() {
        #expect(-15.limitedTo(-5) == -5)
    }

    @Test
    func `limitedTo(_:) returns self if lower in magnitude than parameter, retaining positive sign`() {
        #expect(15.limitedTo(-20) == 15)
    }

    @Test
    func `limitedTo(_:) returns self if lower in magnitude than parameter, retaining negative sign`() {
        #expect(-15.limitedTo(20) == -15)
    }

    @Test
    func `limitedTo(_:) returns parameter if greater in magnitude, retaining positive sign`() {
        #expect(15.limitedTo(-5) == 5)
    }

    @Test
    func `limitedTo(_:) returns parameter if greater in magnitude, retaining negative sign`() {
        #expect(-15.limitedTo(5) == -5)
    }
}
