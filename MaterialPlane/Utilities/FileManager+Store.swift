//
//  FileManager+Store.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/31/26.
//

import Foundation

extension FileManager {
    /// Removes a SwiftData store that nothing reads any more, with the files that SQLite keeps beside it.
    ///
    /// A store that isn't there has already been removed, so nothing is thrown for it.
    /// - Parameter url: Location of the store.
    func removeStore(at url: URL) {
        for suffix in ["", "-shm", "-wal"] {
            let fileURL = url.deletingLastPathComponent()
                .appending(path: url.lastPathComponent + suffix, directoryHint: .notDirectory)
            try? removeItem(at: fileURL)
        }
    }
}
