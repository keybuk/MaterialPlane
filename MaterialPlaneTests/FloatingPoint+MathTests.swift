//
//  FloatingPoint+MathTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/20/26.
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
