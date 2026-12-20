//
//  NSEdgeInsets+Equatable.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/20/26.
//

public import Foundation

extension NSEdgeInsets: @retroactive Equatable {
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.top == rhs.top
            && lhs.left == rhs.left
            && lhs.bottom == rhs.bottom
            && lhs.right == rhs.right
    }
}
