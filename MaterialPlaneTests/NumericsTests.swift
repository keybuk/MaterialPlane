//
//  NumericsTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 1/2/26.
//

import Testing
@testable import MaterialPlane

struct AlmostEqualTests {
    @Test
    func `isAlmostEqual(to:)`() {
        #expect(15.isAlmostEqual(to: 15) == true)
    }

    @Test
    func `isAlmostEqual(to:tolerance:)`() {
        #expect(15.isAlmostEqual(to: 15.001, tolerance: 0.1) == true)
    }

    @Test
    func `isAlmostEqual(to:tolerance:) outside tolerance`() {
        #expect(15.isAlmostEqual(to: 15.1, tolerance: 0.001) == false)
    }

    @Test
    func `isAlmostEqual(to:tolerance:) when not equal`() {
        #expect(15.isAlmostEqual(to: 20) == false)
    }
}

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

struct HighestMagnitudeTests {
    @Test
    func `extendedTo(_:) returns self if greater in magnitude`() {
        #expect(15.extendedTo(5) == 15)
    }

    @Test
    func `extendedTo(_:) returns parameter if greater in magnitude`() {
        #expect(15.extendedTo(20) == 20)
    }

    @Test
    func `extendedTo(_:) returns negative self if greater in magnitude`() {
        #expect(-15.extendedTo(-5) == -15)
    }

    @Test
    func `extendedTo(_:) returns negative parameter if greater in magnitude`() {
        #expect(-15.extendedTo(-20) == -20)
    }

    @Test
    func `extendedTo(_:) returns parameter magnitude, retaining positive sign`() {
        #expect(15.extendedTo(-20) == 20)
    }

    @Test
    func `extendedTo(_:) returns parameter magnitude, retaining negative sign`() {
        #expect(-15.extendedTo(20) == -20)
    }

    @Test
    func `extendedTo(_:) returns self magnitude, retaining positive sign`() {
        #expect(15.extendedTo(-5) == 15)
    }

    @Test
    func `extendedTo(_:) returns self magnitude, retaining negative sign`() {
        #expect(-15.extendedTo(5) == -15)
    }
}

struct RoundedToMultipleOfTests {
    @Test
    func `rounded(toMultipleOf:) nearest lower multiple`() {
        #expect(55.rounded(toMultipleOf: 25) == 50)
    }

    @Test
    func `rounded(toMultipleOf:) nearest higher multiple`() {
        #expect(55.rounded(toMultipleOf: 30) == 60)
    }

    @Test
    func `rounded(toMultipleOf:) negative higher multiple`() {
        #expect(-55.rounded(toMultipleOf: 25) == -50)
    }

    @Test
    func `rounded(toMultipleOf:) negative lower multiple`() {
        #expect(-55.rounded(toMultipleOf: 30) == -60)
    }

    @Test
    func `rounded(toMultipleOf:) already at multiple`() {
        #expect(50.rounded(toMultipleOf: 25) == 50)
    }

    @Test
    func `rounded(toMultipleOf:) at zero`() {
        #expect(0.rounded(toMultipleOf: 25) == 0)
    }

    @Test
    func `rounded(toMultipleOf:rule:) away from zero`() {
        #expect(55.rounded(toMultipleOf: 25, rule: .awayFromZero) == 75)
    }

    @Test
    func `rounded(toMultipleOf:rule:) toward zero`() {
        #expect(55.rounded(toMultipleOf: 30, rule: .towardZero) == 30)
    }
}
