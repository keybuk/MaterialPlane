//
//  CGSize+MathTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/20/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct CGSizeMathTests {
    @Test
    func `rounded(_:)`() {
        #expect(CGSize(width: 22.5, height: 15).rounded(.awayFromZero) == CGSize(width: 23, height: 15))
    }

    @Test
    func `rounded(toMultipleOf:)`() {
        #expect(CGSize(width: 22.5, height: 15)
            .rounded(toMultipleOf: CGSize.square(5)) == CGSize(width: 25, height: 15))
    }

    @Test
    func `rounded(toMultipleOf:rule:)`() {
        #expect(CGSize(width: 22.5, height: 15)
            .rounded(toMultipleOf: CGSize.square(5), rule: .towardZero) == CGSize(width: 20, height: 15))
    }

    @Test
    func `truncatingRemainder(dividingBy:) with CGSize`() {
        let size = CGSize(width: 22.5, height: 15)
        let divisor = CGSize(width: 5, height: 10)
        #expect(size.truncatingRemainder(dividingBy: divisor) == CGSize(
            width: size.width.truncatingRemainder(dividingBy: divisor.width),
            height: size.height.truncatingRemainder(dividingBy: divisor.height),
        ))
    }

    @Test
    func `truncatingRemainder(dividingBy:) with CGFloat`() {
        let size = CGSize(width: 22.5, height: 20)
        let divisor: CGFloat = 5
        #expect(size.truncatingRemainder(dividingBy: divisor) == CGSize(
            width: size.width.truncatingRemainder(dividingBy: divisor),
            height: size.height.truncatingRemainder(dividingBy: divisor),
        ))
    }

    @Test
    func `isAlmostEqual(to:)`() {
        #expect(CGSize(width: 15, height: 10)
            .isAlmostEqual(to: CGSize(width: 15, height: 10)) == true)
    }

    @Test
    func `isAlmostEqual(to:tolerance:)`() {
        #expect(CGSize(width: 15, height: 10)
            .isAlmostEqual(to: CGSize(width: 15.01, height: 10.01), tolerance: 0.1) == true)
    }

    @Test
    func `isFinite on finite`() {
        #expect(CGSize(width: 100, height: 150).isFinite == true)
    }

    @Test
    func `isFinite on infinite`() {
        #expect(CGSize(width: .infinity, height: 150).isFinite == false)
        #expect(CGSize(width: 100, height: .infinity).isFinite == false)
        #expect(CGSize(width: .infinity, height: .infinity).isFinite == false)
    }

    @Test
    func `isFinite on NaN`() {
        #expect(CGSize(width: .nan, height: 150).isFinite == false)
        #expect(CGSize(width: 100, height: .nan).isFinite == false)
        #expect(CGSize(width: .nan, height: .nan).isFinite == false)
    }
}
