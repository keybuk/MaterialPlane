//
//  Archive+Recombine.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/30/25.
//

import Foundation
import ZIPFoundation

extension Archive {
    enum RecombineError: Error {
        case fixFailed
    }

    static func recombine(_ source: URL, to destination: URL) async throws {
        let zipURL = URL(filePath: "/usr/bin/zip")
        let arguments = [
            "--fix",
            source.standardizedFileURL.path(percentEncoded: false),
            "--out",
            destination.standardizedFileURL.path(percentEncoded: false),
        ]

        try await withCheckedThrowingContinuation { continuation in
            do {
                try Process.run(zipURL, arguments: arguments) { process in
                    if process.terminationStatus == 0 {
                        continuation.resume()
                    } else {
                        continuation.resume(throwing: RecombineError.fixFailed)
                    }
                }
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }
}
