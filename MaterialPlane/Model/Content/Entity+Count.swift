//
//  Entity+Count.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/29/26.
//

import FifthEdition
import Foundation

extension Entity {
    /// Kinds of content that a source is summarized by, those that say the most about a source first.
    ///
    /// The order settles which of two kinds a source has the same number of comes first.
    static let summarized: [Entity] = [
        .creature,
        .spell,
        .item,
        .class,
        .subclass,
        .species,
        .background,
        .feat,
        .optionalFeature,
        .vehicle,
        .object,
        .trap,
        .hazard,
        .deity,
        .condition,
        .reward,
        .language,
        .recipe,
        .deck,
        .bastionFacility,
        .rule,
        .table,
    ]

    /// Returns a number of this kind of content, such as "409 spells".
    /// - Parameters:
    ///   - count: Number of the kind of content.
    ///   - locale: Locale of the text.
    /// - Returns: Number with the name of the kind, or `nil` for a kind that isn't one of ``summarized``.
    func counted(_ count: Int, locale: Locale = .current) -> String? {
        let counted: AttributedString? = switch self {
        case .background: AttributedString(localized: "^[\(count) background](inflect: true)", locale: locale)
        case .bastionFacility: AttributedString(
                localized: "^[\(count) bastion facility](inflect: true)",
                locale: locale,
            )
        case .class: AttributedString(localized: "^[\(count) class](inflect: true)", locale: locale)
        case .condition: AttributedString(localized: "^[\(count) condition](inflect: true)", locale: locale)
        case .creature: AttributedString(localized: "^[\(count) creature](inflect: true)", locale: locale)
        case .deck: AttributedString(localized: "^[\(count) deck](inflect: true)", locale: locale)
        case .deity: AttributedString(localized: "^[\(count) deity](inflect: true)", locale: locale)
        case .feat: AttributedString(localized: "^[\(count) feat](inflect: true)", locale: locale)
        case .hazard: AttributedString(localized: "^[\(count) hazard](inflect: true)", locale: locale)
        case .item: AttributedString(localized: "^[\(count) item](inflect: true)", locale: locale)
        case .language: AttributedString(localized: "^[\(count) language](inflect: true)", locale: locale)
        case .object: AttributedString(localized: "^[\(count) object](inflect: true)", locale: locale)
        case .optionalFeature: AttributedString(
                localized: "^[\(count) optional feature](inflect: true)",
                locale: locale,
            )
        case .recipe: AttributedString(localized: "^[\(count) recipe](inflect: true)", locale: locale)
        case .reward: AttributedString(localized: "^[\(count) reward](inflect: true)", locale: locale)
        case .rule: AttributedString(localized: "^[\(count) rule](inflect: true)", locale: locale)
        case .species: AttributedString(localized: "^[\(count) species](inflect: true)", locale: locale)
        case .spell: AttributedString(localized: "^[\(count) spell](inflect: true)", locale: locale)
        case .subclass: AttributedString(localized: "^[\(count) subclass](inflect: true)", locale: locale)
        case .table: AttributedString(localized: "^[\(count) table](inflect: true)", locale: locale)
        case .trap: AttributedString(localized: "^[\(count) trap](inflect: true)", locale: locale)
        case .vehicle: AttributedString(localized: "^[\(count) vehicle](inflect: true)", locale: locale)
        default: nil
        }

        // The name is only made to agree with the number in attributed text.
        if let counted { return String(counted.characters) } else { return nil }
    }
}
