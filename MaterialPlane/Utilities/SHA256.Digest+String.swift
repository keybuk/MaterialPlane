//
//  SHA256.Digest+String.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/20/26.
//

import CryptoKit
import Foundation

extension SHA256.Digest {
    var digestString: String {
        "sha256:" + Data(self).map { byte in
            String(format: "%02x", byte)
        }.joined()
    }
}
