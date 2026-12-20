//
//  Session.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/18/26.
//

import SwiftUI

/// Session linking Dungeon Master and Player views.
///
/// Session conforms to `Identifiable` so that the identifier is a valid value to `WindowGroup` and `openWindow`, and so
/// that the instance persists across view updates.
///
/// Session conforms to `RawRepresentable` so that the identifier can be persistent with `@SceneStorage`, so that a
/// restored `DungeonMasterView` remains linked to restored `PlayerView` windows.
///
/// Session conforms to `Observable` so that changes to the ``dungeon`` can be observed by the `PlayerView`.
@MainActor
@Observable
final class Session: Identifiable {
    typealias ID = UUID

    /// Active sessions, by identifier.
    private static var sessions: [Session.ID: Weak<Session>] = [:]

    /// Identifier of the session.
    let id: ID

    /// Current Dungeon instance for the session.
    weak var dungeon: Dungeon?

    /// Create a session.
    /// - Parameter id: Identifier of the session.
    init(id: ID = UUID()) {
        self.id = id
        Self.sessions[self.id] = Weak(self)
    }

    isolated deinit {
        Self.sessions.removeValue(forKey: self.id)
    }

    /// Returns session with the given identifier.
    /// - Parameter id: Session identifier.
    /// - Returns: Session if active, otherwise `nil`.
    static func with(id: ID) -> Session? {
        sessions[id]?.value
    }
}

extension Session: RawRepresentable {
    typealias RawValue = String

    var rawValue: String {
        id.uuidString
    }

    convenience init?(rawValue: RawValue) {
        guard let uuid = UUID(uuidString: rawValue) else {
            preconditionFailure("Session identifier \(rawValue) is not a valid UUID")
        }
        self.init(id: uuid)
    }
}
