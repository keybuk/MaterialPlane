//
//  FileHandle+CryptoTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/20/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct FileHandleDigestTests {
    @Test
    func `sha 256`() throws {
        #expect(try FileHandle(forReadingFrom: URL.resource("map-winter-camp-day-23x16", extension: "webp"))
            .sha256().digestString == "sha256:ed25f2600233282036bd5ae5e698257dbfed00176a127cf3f6244386584f7d94")
    }
}
