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
@testable import MaterialPlane

extension Snapshotting where Value == CGImage, Format == NSImage {
    static let image: Snapshotting = Snapshotting<NSImage, NSImage>
        .image
        .pullback { cgImage in
            NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
        }
}

extension Snapshotting where Value == SKTexture, Format == NSImage {
    static let image: Snapshotting = Snapshotting<CGImage, NSImage>
        .image
        .pullback { texture in texture.cgImage() }
}

func assertSnapshot<Value>(of value: @autoclosure () throws -> Value,
                           as snapshotting: Snapshotting<Value, some Any>,
                           named name: String? = nil,
                           record: SnapshotTestingConfiguration.Record? = .failed,
                           timeout: TimeInterval = 5,
                           fileID: StaticString = #file,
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

    let failure = try verifySnapshot(of: value(),
                                     as: snapshotting,
                                     // Fixed so that iterations use the same snapshot.
                                     named: name ?? "1",
                                     // Defaults to `.failed` so we get attachments for test case failures, since we
                                     // can't save on macOS anyway
                                     // due to the sandbox.
                                     record: record,
                                     // Use a better names directory.
                                     snapshotDirectory: snapshotsDirectory.filePath,
                                     timeout: timeout,
                                     fileID: fileID,
                                     file: filePath,
                                     testName: testName,
                                     line: line,
                                     column: column)
    guard let message = failure else { return }
    Issue.record(Comment(rawValue: message),
                 sourceLocation: SourceLocation(fileID: fileID.description,
                                                filePath: filePath.description,
                                                line: Int(line),
                                                column: Int(column)))
}
