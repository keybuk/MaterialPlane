//
//  Asset.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/3/26.
//

import Foundation

/// Reference to the image or video file of a map or token.
///
/// The ``filename`` is the name of the file within the dungeon document, and is the only part that's saved. Until the
/// document is saved with the asset in it, the file is found at ``source`` instead.
struct Asset: Sendable {
    /// Name of the file within the dungeon document.
    ///
    /// This starts out as the name of the original file. When the dungeon is saved, an asset whose filename is
    /// already used by a different file is numbered to keep them apart, and the filename is updated to match.
    var filename: String

    /// URL of the file outside of any dungeon document.
    ///
    /// Set when the asset is imported, pasted, or created for a creature; never saved.
    var source: URL?

    /// Create an asset.
    /// - Parameters:
    ///   - filename: Name of the file within the dungeon document.
    ///   - source: URL of the file outside of any dungeon document.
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

    /// Returns a filename for the asset that isn't already in use, numbering it if necessary.
    /// - Parameter usedFilenames: Lowercased filenames that are already in use.
    /// - Returns: ``filename`` if it isn't in use, otherwise a numbered form of it such as "Goblin~2.webp".
    ///
    /// The asset keeps its filename, including a number it was given by an earlier save, for as long as nothing else
    /// is using it, so that files in a saved document aren't renamed without need. Only when it has to change is
    /// the old number dropped, and the first free one used instead.
    ///
    /// Filenames are compared without regard to case, since the file system usually doesn't distinguish it.
    func uniqueFilename(among usedFilenames: Set<String>) -> String {
        if !usedFilenames.contains(filename.lowercased()) {
            return filename
        }

        // "Goblin~2.webp" is numbered from "Goblin.webp"
        var (name, pathExtension) = filename.nameAndPathExtension
        if let separator = name.lastIndex(of: Self.numberSeparator),
           separator > name.startIndex,
           name[name.index(after: separator)...].isNumber
        {
            name = String(name[..<separator])
        }

        let unnumberedFilename = String(name: name, pathExtension: pathExtension)
        if !usedFilenames.contains(unnumberedFilename.lowercased()) {
            return unnumberedFilename
        }

        return (2...).lazy
            .map { String(name: "\(name)\(Self.numberSeparator)\($0)", pathExtension: pathExtension) }
            .first { !usedFilenames.contains($0.lowercased()) }!
    }
}

private extension String {
    /// The name of a file and its path extension, which is empty if it has none.
    var nameAndPathExtension: (name: String, pathExtension: String) {
        let url = URL(filePath: self, directoryHint: .notDirectory)
        return (url.deletingPathExtension().lastPathComponent, url.pathExtension)
    }

    /// Create the name of a file from a name and a path extension.
    /// - Parameters:
    ///   - name: Name of the file without an extension.
    ///   - pathExtension: Path extension, or an empty string for none.
    init(name: String, pathExtension: String) {
        self = if pathExtension.isEmpty { name } else { "\(name).\(pathExtension)" }
    }
}

private extension StringProtocol {
    /// Whether the string is made up of one or more ASCII digits.
    var isNumber: Bool {
        !isEmpty && allSatisfy { $0.isASCII && $0.isNumber }
    }
}
