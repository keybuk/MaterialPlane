//
//  Decodable+Init.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/16/26.
//

import Foundation

nonisolated extension Decodable {
    /// Initialize by decoding a JSON object.
    /// - Parameters:
    ///   - data: The JSON object to decode..
    ///   - decoder: The JSON decoder to use.
    init(from data: Data, using decoder: JSONDecoder = JSONDecoder()) throws {
        self = try decoder.decode(Self.self, from: data)
    }
}
