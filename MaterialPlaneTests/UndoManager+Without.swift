//
//  UndoManager+Without.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/13/26.
//

import Foundation

extension UndoManager {
    /// Perform actions with undo registration disabled.
    /// - Parameter action: Actions to perform.
    /// - Returns: Return value from `action`.
    func withoutUndoRegistration<T, E>(_ action: () throws(E) -> T) throws(E) -> T {
        disableUndoRegistration()
        defer { enableUndoRegistration() }

        return try action()
    }
}
