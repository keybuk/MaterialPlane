//
//  SignedNumeric+Magnitude.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/2/26.
//

import Foundation

extension SignedNumeric where Self: Comparable {
    /// Returns the value of the smallest magnitude, with the sign of the this number.
    /// - Parameters:
    ///   - other: A value to compare against.
    /// - Returns: `self` if it has a smaller magnitude than `other`, otherwise `other` retaining the sign of `self`
    func limitedTo(_ other: Self) -> Self {
        min(abs(self), abs(other)) * (self < 0 ? -1 : 1)
    }

    /// Returns the value of the largest magnitude, with the sign of this number.
    /// - Parameters:
    ///   - other: A value to compare against.
    /// - Returns: `self` if it has a larger magnitude than `other`, otherwise `other` retaining the sign of `self`
    func extendedTo(_ other: Self) -> Self {
        max(abs(self), abs(other)) * (self < 0 ? -1 : 1)
    }
}
