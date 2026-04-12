//
//  Snapshotting.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/25/26.
//

import AppKit
@preconcurrency import SnapshotTesting
import SpriteKit
import Testing

public extension Snapshotting where Value == CGImage, Format == NSImage {
    static let image: Snapshotting = Snapshotting<NSImage, NSImage>
        .image
        .pullback { cgImage in
            NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
        }
}

public extension Snapshotting where Value == SKTexture, Format == NSImage {
    static let image: Snapshotting = Snapshotting<CGImage, NSImage>
        .image
        .pullback { texture in texture.cgImage() }
}

public func assertSnapshot<Value>(of value: @autoclosure () throws -> Value,
                                  as snapshotting: Snapshotting<Value, some Any>,
                                  timeout: TimeInterval = 5,
                                  fileID: StaticString = #fileID,
                                  file filePath: StaticString = #filePath,
                                  testName: String = #function,
                                  line: UInt = #line,
                                  column: UInt = #column)
{
    let fileUrl = URL(fileURLWithPath: "\(filePath)", isDirectory: false)
    let snapshotsDirectory = fileUrl
        .deletingLastPathComponent()
        .appendingPathComponent("Snapshots")
        .appendingPathComponent(fileUrl.deletingPathExtension().lastPathComponent)

    let failure = try verifySnapshot(
        of: value(),
        as: snapshotting,
        // Fixed so that iterations use the same snapshot.
        named: "1",
        // Fixed since can't save on macOS due to sandbox.
        record: .failed,
        // Use a better names directory.
        snapshotDirectory: snapshotsDirectory.standardizedFileURL.path(percentEncoded: false),
        timeout: timeout,
        fileID: fileID,
        file: filePath,
        testName: testName,
        line: line,
        column: column,
    )
    guard let message = failure else { return }
    Issue.record(
        Comment(rawValue: message),
        sourceLocation: SourceLocation(
            fileID: fileID.description,
            filePath: filePath.description,
            line: Int(line),
            column: Int(column),
        ),
    )
}
