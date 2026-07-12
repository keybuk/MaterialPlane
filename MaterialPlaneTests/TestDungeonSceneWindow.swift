//
//  TestDungeonSceneWindow.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 4/27/26.
//

import AppKit
import SpriteKit
import Testing
@testable import MaterialPlane

class TestDungeonSceneWindow: NSWindow {
    private var _backingScaleFactor: CGFloat
    override var backingScaleFactor: CGFloat {
        _backingScaleFactor
    }

    private var _eventNumber = 0
    private var eventNumber: Int {
        defer { _eventNumber += 1 }
        return _eventNumber
    }

    init(backingScaleFactor: CGFloat = 2) {
        _backingScaleFactor = backingScaleFactor
        super.init(contentRect: CGRect(origin: .zero, size: CGSize(width: 400, height: 400)),
                   styleMask: .borderless,
                   backing: .buffered,
                   defer: true)
    }

    func presentView(_ view: DungeonSceneView) {
        contentView = view

        view.scene.displaySize = view.scene.dungeon.gridSize
        view.scene.setCamera(scale: .square(1.0))
        view.scene.update(ProcessInfo.processInfo.systemUptime)
    }

    enum RelativeTo {
        case scene
        case camera
    }

    private func locationFrom(point: CGPoint, relativeTo: RelativeTo) -> CGPoint {
        switch relativeTo {
        case .scene:
            (contentView as! DungeonSceneView).scene.convertPoint(toView: point)
        case .camera:
            frame.mid + (point - .zero)
        }
    }

    @discardableResult
    func keyDownEvent(at point: CGPoint = .zero,
                      relativeTo: RelativeTo = .scene,
                      keyCode: Int = 0,
                      characters: String = "",
                      modifierFlags: NSEvent.ModifierFlags = [])
        throws -> NSEvent
    {
        let event = try #require(NSEvent.keyEvent(with: .keyDown,
                                                  location: locationFrom(point: point, relativeTo: relativeTo),
                                                  modifierFlags: modifierFlags,
                                                  timestamp: ProcessInfo.processInfo.systemUptime,
                                                  windowNumber: windowNumber,
                                                  context: nil,
                                                  characters: characters,
                                                  charactersIgnoringModifiers: characters,
                                                  isARepeat: false,
                                                  keyCode: UInt16(keyCode)))
        contentView?.keyDown(with: event)
        return event
    }

    @discardableResult
    func keyUpEvent(at point: CGPoint = .zero,
                    relativeTo: RelativeTo = .scene,
                    keyCode: Int = 0,
                    characters: String = "",
                    modifierFlags: NSEvent.ModifierFlags = [])
        throws -> NSEvent
    {
        let event = try #require(NSEvent.keyEvent(with: .keyUp,
                                                  location: locationFrom(point: point, relativeTo: relativeTo),
                                                  modifierFlags: modifierFlags,
                                                  timestamp: ProcessInfo.processInfo.systemUptime,
                                                  windowNumber: windowNumber,
                                                  context: nil,
                                                  characters: characters,
                                                  charactersIgnoringModifiers: characters,
                                                  isARepeat: false,
                                                  keyCode: UInt16(keyCode)))
        contentView?.keyUp(with: event)
        return event
    }

    @discardableResult
    func flagsChangedEvent(at point: CGPoint = .zero,
                           relativeTo: RelativeTo = .scene,
                           keyCode: Int = 0,
                           characters: String = "",
                           modifierFlags: NSEvent.ModifierFlags = [])
        throws -> NSEvent
    {
        let event = try #require(NSEvent.keyEvent(with: .flagsChanged,
                                                  location: locationFrom(point: point, relativeTo: relativeTo),
                                                  modifierFlags: modifierFlags,
                                                  timestamp: ProcessInfo.processInfo.systemUptime,
                                                  windowNumber: windowNumber,
                                                  context: nil,
                                                  characters: characters,
                                                  charactersIgnoringModifiers: characters,
                                                  isARepeat: false,
                                                  keyCode: UInt16(keyCode)))
        contentView?.flagsChanged(with: event)
        return event
    }

    @discardableResult
    func mouseDownEvent(at point: CGPoint = .zero,
                        relativeTo: RelativeTo = .scene,
                        modifierFlags: NSEvent.ModifierFlags = [])
        throws -> NSEvent
    {
        let event = try #require(NSEvent.mouseEvent(with: .leftMouseDown,
                                                    location: locationFrom(point: point, relativeTo: relativeTo),
                                                    modifierFlags: modifierFlags,
                                                    timestamp: ProcessInfo.processInfo.systemUptime,
                                                    windowNumber: windowNumber,
                                                    context: nil,
                                                    eventNumber: eventNumber,
                                                    clickCount: 0,
                                                    pressure: 0))
        contentView?.mouseDown(with: event)
        return event
    }

    @discardableResult
    func mouseDraggedEvent(at point: CGPoint = .zero,
                           relativeTo: RelativeTo = .scene,
                           modifierFlags: NSEvent.ModifierFlags = [])
        throws -> NSEvent
    {
        let event = try #require(NSEvent.mouseEvent(with: .leftMouseDragged,
                                                    location: locationFrom(point: point, relativeTo: relativeTo),
                                                    modifierFlags: modifierFlags,
                                                    timestamp: ProcessInfo.processInfo.systemUptime,
                                                    windowNumber: windowNumber,
                                                    context: nil,
                                                    eventNumber: eventNumber,
                                                    clickCount: 0,
                                                    pressure: 0))
        contentView?.mouseDragged(with: event)
        return event
    }

    @discardableResult
    func mouseUpEvent(at point: CGPoint = .zero,
                      relativeTo: RelativeTo = .scene,
                      modifierFlags: NSEvent.ModifierFlags = [],
                      clickCount: Int = 1)
        throws -> NSEvent
    {
        let event = try #require(NSEvent.mouseEvent(with: .leftMouseUp,
                                                    location: locationFrom(point: point, relativeTo: relativeTo),
                                                    modifierFlags: modifierFlags,
                                                    timestamp: ProcessInfo.processInfo.systemUptime,
                                                    windowNumber: windowNumber,
                                                    context: nil,
                                                    eventNumber: eventNumber,
                                                    clickCount: clickCount,
                                                    pressure: 0))
        contentView?.mouseUp(with: event)
        return event
    }

    @discardableResult
    func mouseCancelledEvent(at point: CGPoint = .zero,
                             relativeTo: RelativeTo = .scene,
                             modifierFlags: NSEvent.ModifierFlags = [])
        throws -> NSEvent
    {
        let event = try #require(NSEvent.mouseEvent(with: .mouseCancelled,
                                                    location: locationFrom(point: point, relativeTo: relativeTo),
                                                    modifierFlags: modifierFlags,
                                                    timestamp: ProcessInfo.processInfo.systemUptime,
                                                    windowNumber: windowNumber,
                                                    context: nil,
                                                    eventNumber: eventNumber,
                                                    clickCount: 0,
                                                    pressure: 0))
        contentView?.mouseCancelled(with: event)
        return event
    }
}
