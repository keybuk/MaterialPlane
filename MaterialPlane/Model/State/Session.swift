//
//  Session.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/18/26.
//

import SwiftUI
import Synchronization

/// Session linking Dungeon Master and Player views.
///
/// Session conforms to `Identifiable` so that the identifier is a valid value to `WindowGroup` and `openWindow`, and so
/// that the instance persists across view updaes.
///
/// Session conforms to `RawRepresentable` so that the identifier can be persistent with `@SceneStorage`, so that a
/// restored `DungeonMasterView` remains linked to restored `PlayerView` windows.
///
/// Session conforms to `Observable` so that changes to the ``dungeon`` can be observed by the `PlayerView`.
@Observable
final class Session: Identifiable, RawRepresentable {
    typealias ID = UUID
    let id: ID

    typealias RawValue = String
    var rawValue: String {
        id.uuidString
    }

    /// Current Dungeon instance for the session.
    weak var dungeon: Dungeon?

    /// URL of the Dungeon file.
    var url: URL?

    private nonisolated static let sessions = Mutex<[Session.ID: Weak<Session>]>([:])

    init(id: ID = UUID()) {
        self.id = id
        Self.sessions.withLock { sessions in
            sessions[self.id] = Weak(self)
        }
    }

    convenience init?(rawValue: RawValue) {
        guard let uuid = UUID(uuidString: rawValue) else {
            preconditionFailure("Session identifier \(rawValue) is not a valid UUID")
        }
        self.init(id: uuid)
    }

    deinit {
        _ = Self.sessions.withLock { sessions in
            sessions.removeValue(forKey: self.id)
        }
    }

    /// Returns session with the given identifier.
    /// - Parameter id: Session identifier.
    /// - Returns: Session if active, otherwise `nil`.
    static func with(id: ID) -> Session? {
        sessions.withLock { sessions in
            sessions[id]?.value
        }
    }
}
