//
//  Token+HitPointsTests.swift
//  MaterialPlaneTests
//

import FifthEdition
import Foundation
import Testing
@testable import MaterialPlane

struct TokenHitPointsTests {
    @Test
    func `init(maximum:) starts at maximum`() {
        let hitPoints = Token.HitPoints(maximum: 12)
        #expect(hitPoints.current == 12)
        #expect(hitPoints.maximum == 12)
    }

    @Test
    func `damaged(by:) subtracts from current`() {
        let hitPoints = Token.HitPoints(maximum: 12).damaged(by: 5)
        #expect(hitPoints == Token.HitPoints(current: 7, maximum: 12))
    }

    @Test
    func `damaged(by:) stops at zero`() {
        let hitPoints = Token.HitPoints(maximum: 12).damaged(by: 50)
        #expect(hitPoints == Token.HitPoints(current: 0, maximum: 12))
    }

    @Test
    func `healed(by:) adds to current`() {
        let hitPoints = Token.HitPoints(current: 2, maximum: 12).healed(by: 5)
        #expect(hitPoints == Token.HitPoints(current: 7, maximum: 12))
    }

    @Test
    func `healed(by:) stops at maximum`() {
        let hitPoints = Token.HitPoints(current: 2, maximum: 12).healed(by: 50)
        #expect(hitPoints == Token.HitPoints(current: 12, maximum: 12))
    }

    @Test
    func `withMaximum(_:) reduces current by the same amount`() {
        let hitPoints = Token.HitPoints(current: 10, maximum: 12).withMaximum(8)
        #expect(hitPoints == Token.HitPoints(current: 6, maximum: 8))
    }

    @Test
    func `withMaximum(_:) does not reduce current below zero`() {
        let hitPoints = Token.HitPoints(current: 2, maximum: 12).withMaximum(4)
        #expect(hitPoints == Token.HitPoints(current: 0, maximum: 4))
    }

    @Test
    func `init(forCreature:) uses average hit points`() {
        let token = Token(forCreature: Creature(
            name: "Goblin Warrior",
            source: "TEST",
            hitPoints: .unrollable(formula: "3d6", average: 10),
        ))
        #expect(token.hitPoints == Token.HitPoints(maximum: 10))
    }

    @Test
    func `init(forCreature:) without hit points`() {
        let token = Token(forCreature: Creature(name: "Goblin Warrior", source: "TEST"))
        #expect(token.hitPoints == nil)
    }
}
