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
        #expect(lowestMagnitude(retainingSignOf: 15, limitedTo: 20) == 15)
    }

    @Test("Returns the second positive value if greater in magnitude")
    func secondPositiveValue() {
        #expect(lowestMagnitude(retainingSignOf: 15, limitedTo: 5) == 5)
    }

    @Test("Returns the first negative value if lower in magnitude")
    func firstNegativeValue() {
        #expect(lowestMagnitude(retainingSignOf: -15, limitedTo: -20) == -15)
    }

    @Test("Returns the second negative value if lower in magnitude")
    func secondNegativeValue() {
        #expect(lowestMagnitude(retainingSignOf: -15, limitedTo: -5) == -5)
    }

    @Test("Returns the first value if lower in magnitude than the second, retaining positive sign")
    func firstValuePositive() {
        #expect(lowestMagnitude(retainingSignOf: 15, limitedTo: -20) == 15)
    }

    @Test("Returns the first value if lower in magnitude than the second, retaining negative sign")
    func firstValueNegative() {
        #expect(lowestMagnitude(retainingSignOf: -15, limitedTo: 20) == -15)
    }

    @Test("Returns the second value if greater in magnitude, retaining first value's positive sign")
    func secondValuePositive() {
        #expect(lowestMagnitude(retainingSignOf: 15, limitedTo: -5) == 5)
    }

    @Test("Returns the second value if greater in magnitude, retaining first value's negative sign")
    func secondValueNegative() {
        #expect(lowestMagnitude(retainingSignOf: -15, limitedTo: 5) == -5)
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
