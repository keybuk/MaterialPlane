//
//  CGSize+OperatorsTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/20/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct CGSizeOperatorsTests {
    @Test
    func `negate CGSize`() {
        let size = CGSize(width: 22.5, height: 20)
        #expect(-size == CGSize(width: -size.width, height: -size.height))
    }

    @Test
    func `add CGSize to CGSize`() {
        let lhs = CGSize(width: 10, height: 15)
        let rhs = CGSize(width: 12.5, height: 5)
        #expect(lhs + rhs == CGSize(width: lhs.width + rhs.width, height: lhs.height + rhs.height))

        var size = lhs
        size += rhs
        #expect(size == lhs + rhs)
    }

    @Test
    func `subtract CGSize from CGSize`() {
        let lhs = CGSize(width: 22.5, height: 20)
        let rhs = CGSize(width: 12.5, height: 5)
        #expect(lhs - rhs == CGSize(width: lhs.width - rhs.width, height: lhs.height - rhs.height))

        var size = lhs
        size -= rhs
        #expect(size == lhs - rhs)
    }

    @Test
    func `multiply CGSize by CGSize`() {
        let lhs = CGSize(width: 10, height: 15)
        let rhs = CGSize(width: 2.5, height: 5)
        #expect(lhs * rhs == CGSize(width: lhs.width * rhs.width, height: lhs.height * rhs.height))

        var size = lhs
        size *= rhs
        #expect(size == lhs * rhs)
    }

    @Test
    func `multiply CGSize by CGFloat`() {
        let size = CGSize(width: 10, height: 15)
        let multiplier: CGFloat = 2.5
        #expect(size * multiplier == CGSize(width: size.width * multiplier, height: size.height * multiplier))

        var mutated = size
        mutated *= multiplier
        #expect(mutated == size * multiplier)
    }

    @Test
    func `divide CGSize by CGSize`() {
        let lhs = CGSize(width: 10, height: 15)
        let rhs = CGSize(width: 2.5, height: 5)
        #expect(lhs / rhs == CGSize(width: lhs.width / rhs.width, height: lhs.height / rhs.height))

        var size = lhs
        size /= rhs
        #expect(size == lhs / rhs)
    }

    @Test
    func `divide CGSize by CGFloat`() {
        let size = CGSize(width: 22.5, height: 20)
        let divisor = 2.5
        #expect(size / divisor == CGSize(width: size.width / divisor, height: size.height / divisor))

        var mutated = size
        mutated /= divisor
        #expect(mutated == size / divisor)
    }
}
