//
//  Token+Pasteboard.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/6/26.
//

import AppKit
import OSLog

extension Token {
    /// Returns a pasteboard item representing this token.
    /// - Parameter imageURL: URL of the token's image file, as found by its dungeon.
    /// - Returns: Pasteboard item, or `nil` if the image couldn't be read.
    /// - Throws: An error if the token can't be encoded.
    func pasteboardItem(imageURL: URL?) throws -> NSPasteboardItem? {
        guard let imageURL, let tokenImageData = try? Data(contentsOf: imageURL) else {
            Logger.document.error("Failed to read token image for pasteboard")
            return nil
        }

        let item = NSPasteboardItem()
        guard try item.setData(JSONEncoder().encode(self), forType: .token),
              item.setData(tokenImageData, forType: .tokenImage)
        else {
            Logger.document.error("Failed to set pasteboard data")
            return nil
        }
        return item
    }
}

@MainActor
extension NSPasteboardItem {
    /// Token this pasteboard item presents, or `nil` if not a token.
    ///
    /// The token's image is staged, so that the token can be pasted into any dungeon.
    var token: Token? {
        get throws {
            guard let tokenData = data(forType: .token),
                  let tokenImageData = data(forType: .tokenImage)
            else {
                Logger.document.error("Pasteboard is missing data")
                return nil
            }

            var token = try JSONDecoder().decode(Token.self, from: tokenData)
            guard let asset = token.asset else {
                Logger.document.error("Pasteboard token is missing its asset")
                return nil
            }

            token.asset = try Quartermaster.shared.stage(tokenImageData, filename: asset.name)
            return token
        }
    }
}
