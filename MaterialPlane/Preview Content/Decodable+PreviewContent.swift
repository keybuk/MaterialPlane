//
//  Decodable+PreviewContent.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/18/26.
//

import Foundation

extension Decodable {
    /// Initialize by decoding a 5etools data file from the preview content.
    /// - Parameter path: Relative path of the data file within the 5etools source archive.
    init(previewContentPath path: String) {
        do {
            try self.init(from: Data(contentsOf: URL.previewContent.appending(path: path)))
        } catch {
            preconditionFailure("\(path) could not be decoded as \(Self.self): \(error)")
        }
    }
}
