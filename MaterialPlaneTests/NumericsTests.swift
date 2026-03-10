//
//  NumericsTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 1/2/26.
//

import Testing
@testable import MaterialPlane

struct LowestMagnitudeTests {
    @Test
    func `Returns the first positive value if greater in magnitude`() {
        #expect(15.limitedTo(20) == 15)
    }

    @Test
    func `Returns the second positive value if greater in magnitude`() {
        #expect(15.limitedTo(5) == 5)
    }

    @Test
    func `Returns the first negative value if lower in magnitude`() {
        #expect(-15.limitedTo(-20) == -15)
    }

    @Test
    func `Returns the second negative value if lower in magnitude`() {
        #expect(-15.limitedTo(-5) == -5)
    }

    @Test
    func `Returns the first value if lower in magnitude than the second, retaining positive sign`() {
        #expect(15.limitedTo(-20) == 15)
    }

    @Test
    func `Returns the first value if lower in magnitude than the second, retaining negative sign`() {
        #expect(-15.limitedTo(20) == -15)
    }

    @Test
    func `Returns the second value if greater in magnitude, retaining first value's positive sign`() {
        #expect(15.limitedTo(-5) == 5)
    }

    @Test
    func `Returns the second value if greater in magnitude, retaining first value's negative sign`() {
        #expect(-15.limitedTo(5) == -5)
    }
}

struct AlmostEqualTests {
    @Test
    func `Almost equal when equal`() {
        #expect(15.isAlmostEqual(to: 15) == true)
    }

    @Test
    func `Almost equal with tolerance`() {
        #expect(15.isAlmostEqual(to: 15.001, tolerance: 0.1) == true)
    }

    @Test
    func `Not almost equal with tolerance`() {
        #expect(15.isAlmostEqual(to: 15.1, tolerance: 0.001) == false)
    }

    @Test
    func `Not almost equal when not equal`() {
        #expect(15.isAlmostEqual(to: 20) == false)
    }
}

struct RoundedToMultipleOfTests {
    @Test
    func `Rounded towards nearest lower multiple`() {
        #expect(55.rounded(toMultipleOf: 25) == 50)
    }

    @Test
    func `Rounded towards nearest higher multiple`() {
        #expect(55.rounded(toMultipleOf: 30) == 60)
    }

    @Test
    func `Rounded negative number towards higher multiple`() {
        #expect(-55.rounded(toMultipleOf: 25) == -50)
    }

    @Test
    func `Rounded negative number towards lower multiple`() {
        #expect(-55.rounded(toMultipleOf: 30) == -60)
    }

    @Test
    func `Rounded already at multiple`() {
        #expect(50.rounded(toMultipleOf: 25) == 50)
    }

    @Test
    func `Rounded at zero`() {
        #expect(0.rounded(toMultipleOf: 25) == 0)
    }

    @Test
    func `Rounded away from zero`() {
        #expect(55.rounded(toMultipleOf: 25, rule: .awayFromZero) == 75)
    }

    @Test
    func `Rounded toward zero`() {
        #expect(55.rounded(toMultipleOf: 30, rule: .towardZero) == 30)
    }
}
