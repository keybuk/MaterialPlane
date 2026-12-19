//
//  URL+PreviewContent.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/18/26.
//

import Foundation

extension URL {
    /// URL of the 5etools data subset for use in Xcode Previews.
    ///
    /// `5etools.bundle` contains a subset of the `data/` directory of the 5etools source archive, laid out exactly as
    /// in the archive, so the path constants from FifthEdition such as `Bestiary.jsonIndexPath` can be used to find
    /// files within it. The files are copied verbatim from 5etools, other than leaving out entries that aren't needed,
    /// so they parse just as the real data does.
    ///
    /// Use `Scripts/update-preview-content.py` to refresh the subset from a newer 5etools release, or to add more data.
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
