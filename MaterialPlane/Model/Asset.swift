//
//  Asset.swift
//  MaterialPlane
//

import Foundation

/// Reference to the image or video file of a map or token.
///
/// The ``filename`` is the name of the file within the dungeon document, and is the only part that's saved. Until the
/// document is saved with the asset in it, the file is found at ``source`` instead.
struct Asset: Sendable {
    /// Name of the file within the dungeon document.
    ///
    /// This starts out as the name of the original file. Each time the dungeon is saved, assets for different files
    /// that share a name are numbered to keep them apart, and the filename is updated to match.
    var filename: String

    /// URL of the file outside of any dungeon document.
    ///
    /// Set when the asset is imported, pasted, or created for a creature; never saved.
    var source: URL?

    init(filename: String, source: URL? = nil) {
        self.filename = filename
        self.source = source
    }

    /// Create an asset for a file that's used in place, without copying.
    /// - Parameter url: URL of the file, which must remain readable for as long as the asset is in use.
    init(url: URL) {
        self.init(filename: url.lastPathComponent, source: url.standardizedFileURL)
    }
}

extension Asset: Equatable {}

extension Asset: Hashable {}

// MARK: Numbering

extension Asset {
    /// Separates the name of a file from the number that keeps it apart from other files with the same name.
    private static let numberSeparator: Character = "~"

    /// Prefix that `FileWrapper` used to keep files with the same name apart, in documents saved by older versions.
    private static let fileWrapperSeparator = "__#$!@%!#__"

    /// The filename without any numbering from a previous save.
    ///
    /// Numbering is worked out again on every save, so that a file only keeps its number for as long as it needs it.
    var preferredFilename: String {
        var filename = filename

        // "1__#$!@%!#__Goblin.webp"
        if let separator = filename.range(of: Self.fileWrapperSeparator),
           Self.isNumber(filename[..<separator.lowerBound]),
           separator.upperBound < filename.endIndex
        {
            filename = String(filename[separator.upperBound...])
        }

        // "Goblin~2.webp"
        let (name, pathExtension) = Self.split(filename)
        if let separator = name.lastIndex(of: Self.numberSeparator),
           separator > name.startIndex,
           Self.isNumber(name[name.index(after: separator)...])
        {
            filename = Self.join(String(name[..<separator]), pathExtension)
        }

        return filename
    }

    /// Returns a filename that isn't already in use, numbering it if necessary.
    /// - Parameters:
    ///   - preferredFilename: Filename to use if it's available.
    ///   - usedFilenames: Lowercased filenames that are already in use.
    /// - Returns: `preferredFilename`, or a numbered form of it such as "Goblin~2.webp".
    ///
    /// Filenames are compared without regard to case, since the file system usually doesn't distinguish it.
    static func uniqueFilename(_ preferredFilename: String, among usedFilenames: Set<String>) -> String {
        guard usedFilenames.contains(preferredFilename.lowercased()) else { return preferredFilename }

        let (name, pathExtension) = split(preferredFilename)
        var number = 2
        while true {
            let filename = join("\(name)\(numberSeparator)\(number)", pathExtension)
            if !usedFilenames.contains(filename.lowercased()) {
                return filename
            }
            number += 1
        }
    }

    private static func isNumber(_ string: some StringProtocol) -> Bool {
        !string.isEmpty && string.allSatisfy(\.isASCII) && string.allSatisfy(\.isNumber)
    }

    private static func split(_ filename: String) -> (name: String, pathExtension: String) {
        let url = URL(filePath: filename, directoryHint: .notDirectory)
        return (url.deletingPathExtension().lastPathComponent, url.pathExtension)
    }

    private static func join(_ name: String, _ pathExtension: String) -> String {
        if pathExtension.isEmpty {
            name
        } else {
            "\(name).\(pathExtension)"
        }
    }
}
