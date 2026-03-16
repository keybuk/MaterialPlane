//
//  UndoManagerTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/13/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct UndoManagerTests {
    @Test
    func `withoutUndoRegistration disables undo`() {
        let undoManager = UndoManager()
        undoManager.withoutUndoRegistration {
            undoManager.registerUndo(withTarget: undoManager) { _ in }
        }
        #expect(!undoManager.canUndo)
    }

    @Test
    func `withoutUndoRegistration only disables undo for closure`() {
        let undoManager = UndoManager()
        undoManager.withoutUndoRegistration {
            undoManager.registerUndo(withTarget: undoManager) { _ in }
        }
        undoManager.registerUndo(withTarget: undoManager) { _ in }
        #expect(undoManager.canUndo)
    }

    @Test
    func `withoutUndoRegistration returns value from closure`() {
        let undoManager = UndoManager()
        let value = undoManager.withoutUndoRegistration {
            42
        }
        #expect(value == 42)
    }

    @Test
    func `withoutUndoRegistration throws error closure`() {
        enum TestError: Error {
            case test
        }

        let undoManager = UndoManager()
        #expect(throws: TestError.test.self) {
            try undoManager.withoutUndoRegistration {
                throw TestError.test
            }
        }
    }
}
