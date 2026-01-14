//
//  NSDirectionalEdgeInsets+Equatable.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/4/26.
//

import AppKit

nonisolated extension NSDirectionalEdgeInsets: @retroactive Equatable {
    public static func == (lhs: NSDirectionalEdgeInsets, rhs: NSDirectionalEdgeInsets) -> Bool {
        lhs.leading == rhs.leading
            && lhs.trailing == rhs.trailing
            && lhs.top == rhs.top
            && lhs.bottom == rhs.bottom
    }
}

extension NSDirectionalEdgeInsets {
    /// A directional edge insets structure balanced in each direction for centering within a view.
    ///
    /// ``top`` and ``bottom`` are both set to the larger of the two fields, as are ``leading`` and ``trailing`` giving
    /// an edge insets balanced on all sides that would be centered within the view.
    var centered: NSDirectionalEdgeInsets {
        NSDirectionalEdgeInsets(
            top: max(top, bottom),
            leading: max(leading, trailing),
            bottom: max(top, bottom),
            trailing: max(leading, trailing),
        )
    }
}
