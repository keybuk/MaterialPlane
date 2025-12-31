//
//  Archive+Fix.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/30/25.
//

import Foundation
import ZIPFoundation

extension Archive {
    public enum RecombineError: Error {
        case fixFailed
    }

    public static func recombine(_ source: URL, to destination: URL) async throws {
        let zipURL = URL(filePath: "/usr/bin/zip")
        let arguments = [
            "--fix",
            source.path(),
            "--out",
            destination.path()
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
            } catch let error {
                continuation.resume(throwing: error)
            }
        }
    }
}
