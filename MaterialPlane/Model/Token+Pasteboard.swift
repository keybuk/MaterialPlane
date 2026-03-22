//
//  Token+Pasteboard.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/6/26.
//

import AppKit

nonisolated extension Token {
    /// Pasteboard item representing this token.
    var pasteboardItem: NSPasteboardItem {
        get throws {
            let item = NSPasteboardItem()
            try item.setData(JSONEncoder().encode(self), forType: .token)
            return item
        }
    }
}

extension NSPasteboardItem {
    /// Token this pasteboard item presents, or `nil` if not a token.
    var token: Token? {
        get throws {
            try data(forType: .token)
                .flatMap {
                    try JSONDecoder().decode(Token.self, from: $0)
                }
        }
    }
}
