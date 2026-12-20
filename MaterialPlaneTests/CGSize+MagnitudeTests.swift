//
//  CGSize+MagnitudeTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/20/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct CGSizeMagnitudeTests {
    @Test
    func `min returns its minimum dimension`() {
        let size = CGSize(width: 22.5, height: 20)
        #expect(size.min == min(size.width, size.height))
    }

    @Test
    func `max returns its maximum dimension`() {
        let size = CGSize(width: 22.5, height: 20)
        #expect(size.max == max(size.width, size.height))
    }

    @Test
    func `minMagnitude returns its minimum dimension magnitude`() {
        let size = CGSize(width: 22.5, height: -20)
        #expect(size.minMagnitude == min(abs(size.width), abs(size.height)))
    }

    @Test
    func `maxMagnitude returns its maximum dimension magnitude`() {
        let size = CGSize(width: 22.5, height: -20)
        #expect(size.maxMagnitude == max(abs(size.width), abs(size.height)))
    }

    @Test
    func `abs(_:) with CGSize`() {
        let size = CGSize(width: -22.5, height: -20)
        #expect(abs(size) == CGSize(width: abs(size.width), height: abs(size.height)))
    }
}
