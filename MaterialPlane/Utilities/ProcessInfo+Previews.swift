//
//  ProcessInfo+Previews.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/20/26.
//

import Foundation

extension ProcessInfo {
    /// Environment variable that Xcode sets to `1` in the process that renders previews.
    private static let runningForPreviewsVariable = "XCODE_RUNNING_FOR_PREVIEWS"

    /// Whether this process is rendering Xcode previews.
    var isRunningForPreviews: Bool {
        environment[Self.runningForPreviewsVariable] == "1"
    }
}
