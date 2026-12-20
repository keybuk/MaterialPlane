//
//  Logger+Categories.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/20/26.
//

import OSLog

extension Logger {
    /// Subsystem that every message from the app is logged to.
    private static let subsystem = "com.netsplit.MaterialPlane"

    /// Logger for a ``Dungeon`` document and its contents.
    static let document = Logger(subsystem: subsystem, category: "Document")

    /// Logger for the model layer.
    static let model = Logger(subsystem: subsystem, category: "Model")

    /// Logger for the scene layer.
    static let scene = Logger(subsystem: subsystem, category: "Scene")

    /// Logger for the view layer.
    static let views = Logger(subsystem: subsystem, category: "Views")
}
