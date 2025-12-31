//
//  Archive+Decodable.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/30/25.
//

import Foundation
import ZIPFoundation

extension Archive {
    func extract<T: Decodable>(_ entry: ZIPFoundation.Entry, as type: T.Type = T.self) throws -> T {
        var data = Data()
        let checksum = try extract(entry) { data.append($0) }
        guard checksum == entry.checksum else {
            throw ArchiveError.invalidCRC32
        }

        return try JSONDecoder().decode(T.self, from: data)
    }
}
