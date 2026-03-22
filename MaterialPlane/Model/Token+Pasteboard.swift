//
//  Token+Pasteboard.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/6/26.
//

import AppKit

nonisolated extension Token {
    /// Pasteboard item representing this token.
    var pasteboardItem: NSPasteboardItem? {
        get throws {
            guard let tokenImageData = fileWrapper.serializedRepresentation else {
                print("Failed to serialize FileWrapper for pasteboard")
                return nil
            }

            let item = NSPasteboardItem()
            guard try item.setData(JSONEncoder().encode(self), forType: .token),
                  item.setData(tokenImageData, forType: .tokenImage)
            else {
                print("Failed to set pasteboard data")
                return nil
            }
            return item
        }
    }
}

extension NSPasteboardItem {
    /// Token this pasteboard item presents, or `nil` if not a token.
    var token: Token? {
        get throws {
            guard let tokenData = data(forType: .token),
                  let tokenImageData = data(forType: .tokenImage)
            else {
                print("Pasteboard is missing data")
                return nil
            }

            var token = try JSONDecoder().decode(Token.self, from: tokenData)
            token.fileWrapper = FileWrapper(serializedRepresentation: tokenImageData)
            return token
        }
    }
}
