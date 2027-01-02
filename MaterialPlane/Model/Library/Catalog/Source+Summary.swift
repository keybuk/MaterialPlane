//
//  Source+Summary.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/29/26.
//

import FifthEdition
import Foundation

extension Source {
    /// Number of kinds of content that a summary names.
    static let summaryLength = 3

    /// Returns a line saying what the source mostly holds, such as "409 spells · 223 items · 12 classes".
    ///
    /// The line names the kinds the source has most of, from those of `Entity.summarized`.
    /// - Parameter locale: Locale of the text.
    /// - Returns: Line of text, which is empty when the catalog gives no counts for the source.
    func summary(locale: Locale = .current) -> String {
        // The sort only orders by number, so kinds of the same number keep the order they are listed in.
        Entity.summarized.enumerated()
            .filter { counts[$0.element, default: 0] > 0 }
            .sorted {
                let (lhs, rhs) = (counts[$0.element, default: 0], counts[$1.element, default: 0])
                return if lhs == rhs { $0.offset < $1.offset } else { lhs > rhs }
            }
            .prefix(Self.summaryLength)
            .compactMap { $0.element.counted(counts[$0.element, default: 0], locale: locale) }
            .joined(separator: String(localized: " · ", locale: locale))
    }
}
