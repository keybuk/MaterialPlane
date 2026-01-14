//
//  NumericsTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 1/2/26.
//

import Testing
@testable import MaterialPlane

struct LowestMagnitudeTests {
    @Test("Returns the first positive value if greater in magnitude")
    func firstPositiveValue() {
        #expect(15.limitedTo(20) == 15)
    }

    @Test("Returns the second positive value if greater in magnitude")
    func secondPositiveValue() {
        #expect(15.limitedTo(5) == 5)
    }

    @Test("Returns the first negative value if lower in magnitude")
    func firstNegativeValue() {
        #expect(-15.limitedTo(-20) == -15)
    }

    @Test("Returns the second negative value if lower in magnitude")
    func secondNegativeValue() {
        #expect(-15.limitedTo(-5) == -5)
    }

    @Test("Returns the first value if lower in magnitude than the second, retaining positive sign")
    func firstValuePositive() {
        #expect(15.limitedTo(-20) == 15)
    }

    @Test("Returns the first value if lower in magnitude than the second, retaining negative sign")
    func firstValueNegative() {
        #expect(-15.limitedTo(20) == -15)
    }

    @Test("Returns the second value if greater in magnitude, retaining first value's positive sign")
    func secondValuePositive() {
        #expect(15.limitedTo(-5) == 5)
    }

    @Test("Returns the second value if greater in magnitude, retaining first value's negative sign")
    func secondValueNegative() {
        #expect(-15.limitedTo(5) == -5)
    }
}

struct AlmostEqualTests {
    @Test("Almost equal when equal")
    func almostEqual() {
        #expect(15.isAlmostEqual(to: 15) == true)
    }

    @Test("Almost equal with tolerance")
    func almostEqualWithTolerance() {
        #expect(15.isAlmostEqual(to: 15.001, tolerance: 0.1) == true)
    }

    @Test("Not almost equal with tolerance")
    func notAlmostEqualWithTolerance() {
        #expect(15.isAlmostEqual(to: 15.1, tolerance: 0.001) == false)
    }

    @Test("Not almost equal when not equal")
    func notAlmostEqual() {
        #expect(15.isAlmostEqual(to: 20) == false)
    }
}

struct RoundedToMultipleOfTests {
    @Test("Rounded towards nearest lower multiple")
    func roundedToLowerMultiple() {
        #expect(55.rounded(toMultipleOf: 25) == 50)
    }

    @Test("Rounded towards nearest higher multiple")
    func roundedToHigherMultiple() {
        #expect(55.rounded(toMultipleOf: 30) == 60)
    }

    @Test("Rounded negative number towards higher multiple")
    func roundedNegativeToHigherMultiple() {
        #expect(-55.rounded(toMultipleOf: 25) == -50)
    }

    @Test("Rounded negative number towards lower multiple")
    func roundedNegativeToLowerMultiple() {
        #expect(-55.rounded(toMultipleOf: 30) == -60)
    }

    @Test("Rounded already at multiple")
    func roundedMultiple() {
        #expect(50.rounded(toMultipleOf: 25) == 50)
    }

    @Test("Rounded at zero")
    func roundedZero() {
        #expect(0.rounded(toMultipleOf: 25) == 0)
    }

    @Test("Rounded away from zero")
    func roundedAwayFromZero() {
        #expect(55.rounded(toMultipleOf: 25, rule: .awayFromZero) == 75)
    }

    @Test("Rounded toward zero")
    func roundedTowardZero() {
        #expect(55.rounded(toMultipleOf: 30, rule: .towardZero) == 30)
    }
}
