//
//  Map+Asset.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/24/26.
//

import AVFoundation
import SpriteKit

nonisolated extension Map {
    var skTexture: SKTexture? {
        guard contentType.isSubtype(of: .image),
              let fileWrapper,
              let fileData = fileWrapper.regularFileContents,
              let image = NSImage(data: fileData)
        else { return nil }

        return SKTexture(image: image)
    }

//    var avAsset: AVAsset? {
//        guard contentType.isSubtype(of: .video),
//              let fileWrapper,
//              let fileData = fileWrapper.regularFileContents
//        else { print("FAIL"); return nil }
//
//        // FIXME: Need to clean up temporary files.
//        let tempPath = "\(id.uuidString).preferredFilenameExtension)"
//        let tempURL = URL.temporaryDirectory.appending(path: tempPath, directoryHint: .notDirectory)
//
//        guard let _ = try? fileData.write(to: tempURL) else { print("WRITE FAIL"); return nil }
//
//        print("OK")
//        return AVURLAsset(url: tempURL)
//    }
}
