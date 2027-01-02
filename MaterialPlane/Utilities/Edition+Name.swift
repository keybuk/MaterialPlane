//
//  Edition+Name.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/31/26.
//

import FifthEdition
import Foundation

extension Edition {
    /// Returns the name of the edition, with the year of its rules.
    /// - Parameter locale: Locale of the text.
    /// - Returns: Name of the edition.
    func name(locale: Locale = .current) -> String {
        switch self {
        case .legacy: String(localized: "5e (2014)", locale: locale)
        case .modern: String(localized: "5.5e (2024)", locale: locale)
        }
    }
}
