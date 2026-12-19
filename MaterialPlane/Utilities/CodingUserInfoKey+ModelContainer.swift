//
//  CodingUserInfoKey+ModelContainer.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/19/26.
//

import Foundation

extension CodingUserInfoKey {
    /// Key for the `ModelContainer` of the imported content, used to replace creatures that can't be decoded.
    static let modelContainer = CodingUserInfoKey(rawValue: "modelContainer")!
}
