//
//  Archive+Extract.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/30/25.
//

import Foundation
import ZIPFoundation

extension Archive {
    /// Extract an entry and decode it from JSON.
    /// - Parameters:
    ///   - entry: Entry to extract.
    ///   - _: Type to decode.
    /// - Returns: The decoded value.
    /// - Throws: `ArchiveError.invalidCRC32` if the entry's checksum doesn't match, or an error if it can't be
    ///   extracted or decoded.
    func extract<T: Decodable>(_ entry: ZIPFoundation.Entry, as _: T.Type = T.self) throws -> T {
        var data = Data()
        let checksum = try extract(entry) { data.append($0) }
        guard checksum == entry.checksum else {
            throw ArchiveError.invalidCRC32
        }

        return try JSONDecoder().decode(T.self, from: data)
    }
}
