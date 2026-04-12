//
//  BookIndex.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 4/8/26.
//

import FifthEdition
import Foundation
import SwiftData

@Model
final class BookIndex {
    var name: String
    var source: String

    var data: Data

    @Relationship(inverse: \ContentIndex.bookIndexes)
    var contentIndex: ContentIndex?

    @Relationship(deleteRule: .cascade)
    var creatureIndexes = [CreatureIndex]()

    init?(_ book: Book) {
        name = book.name
        source = book.source

        do {
            data = try JSONEncoder().encode(book)
        } catch {
            print("Book \(book.name) (\(book.source)) could not be encoded: \(error.localizedDescription)")
            return nil
        }
    }
}

extension BookIndex {
    @Transient
    var book: Book {
        get {
            do {
                return try JSONDecoder().decode(Book.self, from: data)
            } catch {
                preconditionFailure(
                    "Book \(name) (\(source)) could not be decoded from BookIndex: \(error.localizedDescription)",
                )
            }
        }
        set {
            do {
                data = try JSONEncoder().encode(newValue)
            } catch {
                preconditionFailure(
                    "Book \(name) (\(source)) could not be encoded into BookIndex: \(error.localizedDescription)",
                )
            }
        }
    }
}
