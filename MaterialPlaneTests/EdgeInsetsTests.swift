//
//  EdgeInsetsTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 1/4/26.
//

import AppKit
import SwiftUI
import Testing
@testable import MaterialPlane

struct EdgeInsetsTests {
    @Test("NSDirectionalEdgeInsets are equatable")
    func equatable() {
        let lhs = NSDirectionalEdgeInsets(top: 5, leading: 10, bottom: 15, trailing: 20)
        let rhs = NSDirectionalEdgeInsets(top: 5, leading: 10, bottom: 15, trailing: 20)
        #expect(lhs == rhs)
    }

    @Test("NSDirectionalEdgeInsets are not equatable when different")
    func inequatable() {
        let lhs = NSDirectionalEdgeInsets(top: 5, leading: 10, bottom: 15, trailing: 20)
        let rhs = NSDirectionalEdgeInsets(top: 10, leading: 5, bottom: 20, trailing: 15)
        #expect(lhs != rhs)
    }

    @Test("NSDirectionalEdgeInsets can be centered")
    func centered() {
        let insets = NSDirectionalEdgeInsets(top: 5, leading: 10, bottom: 15, trailing: 20)
        #expect(insets.centered == NSDirectionalEdgeInsets(top: 15, leading: 20, bottom: 15, trailing: 20))
    }

    @Test("EdgeInsets.edges removes edges")
    func edges() {
        let insets = EdgeInsets(top: 5, leading: 10, bottom: 15, trailing: 20)
        #expect(insets.edges([.top, .bottom]) == EdgeInsets(top: 5, leading: 0, bottom: 15, trailing: 0))
        #expect(insets.edges([.leading, .trailing]) == EdgeInsets(top: 0, leading: 10, bottom: 0, trailing: 20))
    }
}
