//
//  Asset.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/3/26.
//

import Foundation

/// Reference to the image or video file of a map or token.
///
/// An asset refers to exactly one file, either by its name in the dungeon document or by its URL anywhere else.
enum Asset: Sendable {
    /// File in the dungeon document, by its name there.
    case filename(String)

    /// File outside of the dungeon document, by its URL.
    case url(URL)
}

extension Asset: Equatable {}

extension Asset: Hashable {}

extension Asset {
    /// Asset for the default token image, used in place from the app bundle.
    static var defaultToken: Asset {
        guard let url = Bundle.main.url(forResource: "Token", withExtension: "png") else {
            preconditionFailure("Failed to find Token resource")
        }

        return .url(url)
    }
}

extension Asset {
    /// Separates the name of a file from the number that keeps it apart from other files with the same name.
    private static let numberSeparator: Character = "~"

    /// Separates the name of a file from the number that `FileWrapper` put in front of it in older documents.
    private static let fileWrapperSeparator = "__#$!@%!#__"

    /// Name of the file.
    var name: String {
        switch self {
        case let .filename(filename): filename
        case let .url(url): url.lastPathComponent
        }
    }

    /// Name of the file without the number that keeps it apart from other files with the same name.
    ///
    /// "Goblin~2.webp" is numbered from "Goblin.webp", as is "1__#$!@%!#__Goblin.webp" in an older document.
    var preferredName: String {
        // The number comes before the path extension.
        let name = name
        let extensionIndex = name.pathExtensionIndex
        var stem = name[..<extensionIndex]

        if let separator = stem.range(of: Self.fileWrapperSeparator), stem[..<separator.lowerBound].isNumber {
            stem = stem[separator.upperBound...]
        }

        if let separator = stem.lastIndex(of: Self.numberSeparator),
           separator > stem.startIndex,
           stem[stem.index(after: separator)...].isNumber
        {
            stem = stem[..<separator]
        }

        return String(stem + name[extensionIndex...])
    }

    /// URL of the file, or `nil` for a file in the dungeon document, which only its dungeon can find.
    var url: URL? {
        switch self {
        case .filename: nil
        case let .url(url): url
        }
    }

    /// Returns the preferred name of the file with the lowest number that keeps it apart from other files.
    /// - Parameter usedNames: Names of the other files, in lowercase.
    /// - Returns: Name numbered from 2, such as "Goblin~2.webp", that isn't in `usedNames` whatever its case.
    func name(avoiding usedNames: Set<String>) -> String {
        let preferredName = preferredName
        let extensionIndex = preferredName.pathExtensionIndex

        var number = 2
        while true {
            let name = preferredName[..<extensionIndex] + "\(Self.numberSeparator)\(number)"
                + preferredName[extensionIndex...]
            if !usedNames.contains(name.lowercased()) {
                return String(name)
            }

            number += 1
        }
    }
}

private extension StringProtocol {
    /// Whether the string is made up of one or more ASCII digits.
    var isNumber: Bool {
        !isEmpty && allSatisfy { $0.isASCII && $0.isNumber }
    }

    /// Index of the path extension, which begins at the last period that isn't the first character.
    ///
    /// The end of the string if it has no path extension.
    var pathExtensionIndex: Index {
        if let period = lastIndex(of: "."), period > startIndex {
            period
        } else {
            endIndex
        }
    }
}
