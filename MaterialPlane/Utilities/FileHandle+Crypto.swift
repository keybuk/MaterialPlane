//
//  FileHandle+Crypto.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/25.
//

import CryptoKit
import Foundation

extension FileHandle {
    /// Returns the SHA-256 digest of the rest of the file.
    /// - Returns: SHA-256 digest of the contents read.
    /// - Throws: An error if the file can't be read.
    func sha256() throws -> SHA256.Digest {
        var hasher = SHA256()
        while let chunk = try read(upToCount: 64 * 1024), !chunk.isEmpty {
            hasher.update(data: chunk)
        }

        return hasher.finalize()
    }
}
