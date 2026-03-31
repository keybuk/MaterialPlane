//
//  NSEdgeInsets+Center.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/4/26.
//

import AppKit

nonisolated extension NSEdgeInsets: @retroactive Equatable {
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.top == rhs.top
            && lhs.left == rhs.left
            && lhs.bottom == rhs.bottom
            && lhs.right == rhs.right
    }
}

nonisolated extension NSEdgeInsets {
    /// An edge insets structure whose top, left, bottom, and right fields all have a value of 0.
    static let zero = NSEdgeInsetsZero

    /// An edge insets structure balanced in each direction for centering within a view.
    ///
    /// `top` and `bottom` are both set to the larger of the two fields, as are `left` and `right` giving
    /// an edge insets balanced on all sides that would be centered within the view.
    var centered: Self {
        Self(
            top: max(top, bottom),
            left: max(left, right),
            bottom: max(top, bottom),
            right: max(left, right),
        )
    }
}
