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
        #expect(try FileHandle(forReadingFrom: URL.resource("map-forest-cottage-32x18", extension: "png"))
            .sha256().digestString == "sha256:2cace650705c083471ff81e7e4e4958b9205df21d1050e051700c876bfb6af17")
    }
}
