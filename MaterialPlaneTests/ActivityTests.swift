//
//  ActivityTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 4/14/26.
//

import IdentifiedCollections
import Testing
@testable import MaterialPlane

struct ActivityTests {
    @Test
    func `append(title:systemImage:) creates an activity with nil progreess`() async {
        let activities = await Activities()
        let activity = await activities.append(title: "Test", systemImage: "star.fill")

        #expect(activity.title == "Test")
        #expect(activity.systemImage == "star.fill")
        #expect(activity.progress == nil)

        #expect(await !activities.current.isEmpty)
        #expect(await activities.current.index(id: activity.id) != nil)
    }

    @Test
    func `append(title:systemImage:total:) creates an activity with zero progress`() async {
        let activities = await Activities()
        let activity = await activities.append(title: "Test", systemImage: "star.fill", total: 1)

        #expect(activity.title == "Test")
        #expect(activity.systemImage == "star.fill")
        #expect(activity.progress == 0)
        #expect(activity.total == 1)

        #expect(await !activities.current.isEmpty)
        #expect(await activities.current.index(id: activity.id) != nil)
    }

    @Test
    func `update(_:) updates an activitiy`() async {
        let activities = await Activities()
        var activity = await activities.append(title: "Test", systemImage: "star.fill", total: 1)

        activity.progress = 0.5
        await activities.update(activity)

        #expect(await activities.current[id: activity.id]?.progress == 0.5)
    }

    @Test
    func `remove(_:) removes an activitiy`() async {
        let activities = await Activities()
        let activity = await activities.append(title: "Test", systemImage: "star.fill")

        await activities.remove(activity)

        #expect(await activities.current.isEmpty)
    }

    @Test
    func `deferredRemove(_:) can be used in synchronous defer`() async {
        let activities = await Activities()
        while true {
            let activity = await activities.append(title: "Test", systemImage: "star.fill")
            defer { activities.deferredRemove(activity) }

            break
        }

        #expect(await activities.current.isEmpty)
    }
}
