//
//  HomebrewContent+Codable.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 5/6/26.
//

import FifthEdition
import Foundation

extension HomebrewContent.Meta: Codable {
    enum CodingKeys: String, CodingKey {
        case name = "n"
        case abbreviation = "a"
        case status = "s"
        case edition = "e"
        case isPartnered = "p"
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name = try container.decode([String].self, forKey: .name)
        abbreviation = try container.decode([String].self, forKey: .abbreviation)
        status = try container.decodeIfPresent(Homebrew.Meta.Status.self, forKey: .status)

        switch try container.decode(Int.self, forKey: .edition) {
        case 0: edition = .legacy
        case 1: edition = .modern
        default:
            throw DecodingError.dataCorruptedError(forKey: .edition,
                                                   in: container,
                                                   debugDescription: "Unknown edition")
        }

        isPartnered = try container.decodeIfPresent(Int.self, forKey: .isPartnered) ?? 0 == 1
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(name, forKey: .name)
        try container.encode(abbreviation, forKey: .abbreviation)
        try container.encodeIfPresent(status, forKey: .status)

        switch edition {
        case .legacy: try container.encode(0, forKey: .edition)
        case .modern: try container.encode(1, forKey: .edition)
        }

        if isPartnered {
            try container.encode(1, forKey: .isPartnered)
        }
    }
}

extension HomebrewContent.Timestamp: Codable {
    enum CodingKeys: String, CodingKey {
        case added = "a"
        case lastModified = "m"
        case published = "p"
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        added = try container.decodeIfPresent(TimeInterval.self, forKey: .added)
            .flatMap { $0 != 0 ? Date(timeIntervalSince1970: $0) : nil }
        lastModified = try Date(timeIntervalSince1970: container.decode(TimeInterval.self, forKey: .lastModified))
        published = try container.decodeIfPresent(TimeInterval.self, forKey: .published)
            .map { Date(timeIntervalSince1970: $0) }
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(added?.timeIntervalSince1970 ?? 0, forKey: .added)
        try container.encode(lastModified.timeIntervalSince1970, forKey: .lastModified)
        try container.encodeIfPresent(published?.timeIntervalSince1970, forKey: .published)
    }
}
