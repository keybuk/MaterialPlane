//
//  Numerics.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/2/26.
//

import Foundation

/// Returns the value of the smallest magnitude, with the sign of the first.
/// - Parameters:
///   - x: A value to compare and retain the sign of.
///   - y: Another value to compare.
/// - Returns: x if it has a smaller magnitude than y, otherwise y with the sign of x.
func lowestMagnitude<T>(retainingSignOf x: T, limitedTo y: T) -> T
    where T: Comparable, T: SignedNumeric
{
    min(abs(x), abs(y)) * (x < 0 ? -1 : 1)
}
