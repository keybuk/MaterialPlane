//
//  URLSession+Download.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 4/6/26.
//

import AsyncAlgorithms
import CryptoKit
import Foundation

extension URLSession {
    /// Error downloading a file.
    enum DownloadError: Error {
        /// Downloaded file doesn't match its expected digest.
        case digestMismatch
    }
}

extension URLSession {
    /// Retrieves the contents of a URL into a target file with digest verification and progress reporting.
    /// - Parameters:
    ///   - url: The URL to retrieve.
    ///   - targetURL: The target URL to download into.
    ///   - digest: Expected digest of the content.
    ///   - progress: Called during download to report progress.
    ///   - validating: Called while an existing `targetURL` is being validated.
    /// - Returns: The `URLResponse` or `nil` if no download was performed.
    ///
    /// If `targetURL` already exists and `digest` is not `nil`, the existing file will be checked and if the digest
    /// matches, this method will return `nil` without downloading `url` again.
    func download(from url: URL,
                  into targetURL: URL,
                  digest: String? = nil,
                  progress: sending (Int64, Int64) async -> Void = { _, _ in },
                  validating: sending () async -> Void = {})
        async throws -> URLResponse?
    {
        // If the target already exists, and the digest matches that in the asset, we can avoid downloading again.
        if let handle = try? FileHandle(forReadingFrom: targetURL) {
            await validating()
            if let digest, digest.hasPrefix("sha256:"),
               try handle.sha256().digestString == digest
            {
                return nil
            }
        }

        // Download the file, verifying the digest as we go.
        guard FileManager.default.createFile(atPath: targetURL.filePath, contents: nil) else {
            throw URLError(.cannotCreateFile)
        }

        let handle = try FileHandle(forWritingTo: targetURL)
        var hasher = SHA256()
        var bytesWritten: Int64 = 0

        let (bytes, response) = try await bytes(from: url)
        let chunkLength = response.expectedContentLength >= 0
            ? max(Int(clamping: response.expectedContentLength / 100), 1)
            : 64 * 1024

        for try await chunk in bytes.chunks(ofCount: chunkLength) {
            guard !chunk.isEmpty else { continue }

            if let digest, digest.hasPrefix("sha256:") {
                hasher.update(data: chunk)
            }
            try handle.write(contentsOf: chunk)

            if response.expectedContentLength >= 0 {
                bytesWritten += Int64(chunk.count)
                await progress(bytesWritten, response.expectedContentLength)
            }
        }

        try handle.close()
        if let digest, digest.hasPrefix("sha256:") {
            guard hasher.finalize().digestString == digest else {
                throw DownloadError.digestMismatch
            }
        }

        return response
    }
}
