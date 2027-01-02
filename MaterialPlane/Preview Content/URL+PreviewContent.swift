//
//  URL+PreviewContent.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/18/26.
//

import Foundation

extension URL {
    /// URL of the 5etools archive for use in Xcode Previews.
    ///
    /// `5etools.bundle` is a small 5etools archive of *Lairs & Leases*, a made-up game described in
    /// `Lairs and Leases.md` beside it. It is laid out exactly as the real archive is, so the paths from FifthEdition
    /// such as `Bestiary.location` can be used to find files within it, and its files follow the 5etools schema so
    /// they parse just as the real data does.
    ///
    /// `5etools.bundle` is a development asset, so it isn't included in archived builds of the app; this must only be
    /// used from Previews.
    static let previewContent: URL = {
        guard let url = Bundle.main.url(forResource: "5etools", withExtension: "bundle") else {
            preconditionFailure("5etools.bundle is missing; preview content can only be used in Previews")
        }
        return url
    }()
}
