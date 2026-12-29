//
//  SearchIndex+Codable.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition
import Foundation

extension SearchIndex {
    enum CodingKeys: String, CodingKey {
        case records = "x"
        case metadata = "m"
    }

    enum MetadataCodingKeys: String, CodingKey {
        case sources = "s"
    }
}

extension SearchIndex: Decodable {
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        // The metadata numbers the sources, and a record gives the number of its source.
        let metadataContainer = try container.nestedContainer(keyedBy: MetadataCodingKeys.self, forKey: .metadata)
        let sourceNumbers = try metadataContainer.decode([String: Int].self, forKey: .sources)
        let sources = Dictionary(sourceNumbers.map { ($1, $0) }, uniquingKeysWith: { first, _ in first })

        records = try container.decode([Record].self, forKey: .records, configuration: sources)
    }
}

extension SearchIndex.Record {
    enum CodingKeys: String, CodingKey {
        case category = "c"
        case page = "p"
        case source = "s"
        case name = "n"
    }
}

extension SearchIndex.Record: DecodableWithConfiguration {
    /// Decodes a record of the index.
    /// - Parameters:
    ///   - decoder: Decoder to read data from.
    ///   - configuration: Source identifiers, by their number in the metadata of the index.
    /// - Throws: `DecodingError` when the data is not valid, or gives the number of a source the metadata lacks.
    init(from decoder: any Decoder, configuration: [Int: String]) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        // Categories are numbered by `Parser.CAT_ID_TO_PROP` in the `js/parser.js` of 5etools. A category with no
        // content of its own, or that is newer than this list, has no entity.
        entity = switch try container.decode(Int.self, forKey: .category) {
        case 1: .creature
        case 2: .spell
        case 3: .background
        case 4: .item
        case 5: .class
        case 6: .condition
        case 7: .feat
        case 8, 22, 23, 26, 27, 28, 29, 32, 33, 34, 37, 38, 39: .optionalFeature
        case 9: .psionic
        case 10: .species
        case 11: .reward
        case 12: .rule
        case 13: .adventure
        case 14: .deity
        case 15: .object
        case 16: .trap
        case 17: .hazard
        case 19: .cult
        case 20: .boon
        case 21: .disease
        case 24, 25: .table
        case 30: .classFeature
        case 31: .vehicle
        case 35, 36, 56: .vehicleUpgrade
        case 40: .subclass
        case 41: .subclassFeature
        case 42: .action
        case 43: .language
        case 44: .book
        case 46: .legendaryGroup
        case 47: .characterOption
        case 48: .recipe
        case 49: .status
        case 50: .skill
        case 51: .sense
        case 52: .deck
        case 53: .card
        case 54: .itemMastery
        case 55: .bastionFacility
        case 57: .crochetPattern
        default: nil
        }

        page = try container.decodeIfPresent(Int.self, forKey: .page)

        // The source is usually its number in the metadata, and sometimes the identifier itself.
        do {
            if let number = try container.decodeIfPresent(Int.self, forKey: .source) {
                guard let source = configuration[number] else {
                    throw DecodingError.dataCorruptedError(
                        forKey: .source,
                        in: container,
                        debugDescription: "No source is numbered \(number)",
                    )
                }
                self.source = source
            } else {
                source = nil
            }
        } catch DecodingError.typeMismatch {
            source = try container.decode(String.self, forKey: .source)
        }

        name = try container.decode(String.self, forKey: .name)
    }
}
