//
//  SessionTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/18/26.
//

import Foundation
import Testing
@testable import MaterialPlane

@MainActor
struct SessionTests {
    @Test
    func `init() assigns a unique id each time`() {
        let session1 = Session()
        let session2 = Session()
        #expect(session1.id != session2.id)
    }

    @Test
    func `init(id:) assigns the given id`() {
        let id = UUID()
        let session = Session(id: id)
        #expect(session.id == id)
    }

    @Test
    func `init(rawValue:) obtains the id from the string`() {
        let id = UUID()
        let session = Session(rawValue: id.uuidString)
        #expect(session != nil)
        #expect(session?.id == id)
    }

    @Test
    func `Session.with(id:) returns a known session`() {
        let session = Session()
        let registered = Session.with(id: session.id)
        #expect(registered != nil)
        #expect(registered?.id == session.id)
    }

    @Test
    func `Session.with(id:) returns a session initialized with id`() {
        let session = Session(id: UUID())
        let registered = Session.with(id: session.id)
        #expect(registered != nil)
        #expect(registered?.id == session.id)
    }

    @Test
    func `Session.with(id:) returns a session initialized with rawValue`() throws {
        let session = try #require(Session(rawValue: UUID().uuidString))
        let registered = Session.with(id: session.id)
        #expect(registered != nil)
        #expect(registered?.id == session.id)
    }

    @Test
    func `Session.with(id:) returns nil when unknown`() {
        #expect(Session.with(id: UUID()) == nil)
    }

    @Test
    func `rawValue returns the session id`() {
        let session = Session()
        #expect(session.rawValue == session.id.uuidString)
    }

    @Test
    func `deinit unregisters the session`() {
        let sessionId = Session().id
        #expect(Session.with(id: sessionId) == nil)
    }
}
