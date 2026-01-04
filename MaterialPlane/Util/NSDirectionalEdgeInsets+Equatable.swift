//
//  NSDirectionalEdgeInsets+Equatable.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/4/26.
//

import AppKit

extension NSDirectionalEdgeInsets: @retroactive Equatable {
    public static func == (lhs: NSDirectionalEdgeInsets, rhs: NSDirectionalEdgeInsets) -> Bool {
        lhs.leading == rhs.leading
            && lhs.trailing == rhs.trailing
            && lhs.top == rhs.top
            && lhs.bottom == rhs.bottom
    }
}
