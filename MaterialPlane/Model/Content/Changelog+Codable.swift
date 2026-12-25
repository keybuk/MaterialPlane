//
//  Changelog+Codable.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition
import Foundation

extension Changelog: Decodable {
    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        releases = try container.decode([Release].self)
    }
}

extension Changelog.Release {
    enum CodingKeys: String, CodingKey {
        case version = "ver"
        case title
        case date
    }
}

extension Changelog.Release: Decodable {
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        version = try container.decode(String.self, forKey: .version)
        title = try container.decodeIfPresent(String.self, forKey: .title)
        date = try container.decode(Date.self, forKey: .date, configuration: .iso8601)
    }
}
