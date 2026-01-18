//
//  Asset.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/18/25.
//

import AVFoundation
import Foundation
import SpriteKit
import UniformTypeIdentifiers

struct Asset: Identifiable {
    typealias ID = UUID
    var id: ID

    var name: String
    var contentType: UTType

    var path: String {
        "\(id.uuidString).\(contentType.preferredFilenameExtension!)"
    }

    var url: URL?
    var fileWrapper: FileWrapper?

    private var _data: Data?
    var data: Data? {
        get {
            if let _data {
                _data
            } else if let url {
                try? Data(contentsOf: url)
            } else if let fileData = fileWrapper?.regularFileContents {
                fileData
            } else {
                nil
            }
        }

        set {
            _data = newValue
        }
    }

    private var _skTexture: SKTexture?
    var skTexture: SKTexture? {
        mutating get {
            guard contentType.isSubtype(of: .image) else { return nil }
            if let _skTexture { return _skTexture }

            var image: NSImage?
            if let url {
                image = NSImage(contentsOf: url)
            } else if let fileData = fileWrapper?.regularFileContents {
                image = NSImage(data: fileData)
            } else if let data {
                image = NSImage(data: data)
            }
            guard let image else { return nil }

            _skTexture = SKTexture(image: image)
            return _skTexture
        }
    }

    private var _avAsset: AVAsset?
    var avAsset: AVAsset? {
        mutating get {
            guard contentType.isSubtype(of: .video) else { return nil }
            if let _avAsset { return _avAsset }

            if let url {
                _avAsset = AVURLAsset(url: url)
            } else if let data = fileWrapper?.regularFileContents ?? data {
                let tempURL = URL.temporaryDirectory.appending(path: path, directoryHint: .notDirectory)
                guard let _ = try? data.write(to: tempURL) else { return nil }

                _avAsset = AVURLAsset(url: tempURL)
            }

            return _avAsset
        }
    }

    init(id: UUID, name: String, contentType: UTType, url: URL? = nil, data: Data? = nil) {
        self.id = id
        self.name = name
        self.contentType = contentType
        if let url { self.url = url }
        if let data { self.data = data }
    }
}
