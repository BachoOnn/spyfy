//
//  MapLayoutTests.swift
//  SpyfyTests
//
//  Created by BOniani on 21/12/2026.
//

import UIKit
import XCTest
@testable import Spyfy

final class MapLayoutTests: XCTestCase {
    private func graph(_ steps: [(ScreenEvent.Kind, String)]) -> ScreenGraph {
        ScreenGraph(events: steps.map { ScreenEvent(screen: $0.1, kind: $0.0) })
    }

    func testTreeHasOneRowPerStep() {
        let map = graph([(.root, "Home"), (.push, "Article"), (.push, "Comments"), (.dismiss, "x")])
        let layout = MapLayout(graph: map, section: "Home", width: 390)
        XCTAssertEqual(layout.boxes.map(\.name), ["Home", "Article", "Comments"])
        XCTAssertEqual(layout.boxes.map(\.kind), [.root, .push, .push])
        let rows = Set(layout.boxes.map(\.frame.minY))
        XCTAssertEqual(rows.count, 3)
        XCTAssertEqual(layout.lines.count, 2)
    }

    func testSiblingsShareARowAndKeepTheirKind() {
        let map = graph([
            (.root, "Home"), (.push, "Article"), (.pop, "Article"), (.reappear, "Home"),
            (.fullScreen, "Player"),
        ])
        let layout = MapLayout(graph: map, section: "Home", width: 390)
        let article = layout.boxes[1], player = layout.boxes[2]
        XCTAssertEqual(article.frame.minY, player.frame.minY)
        XCTAssertLessThan(article.frame.maxX, player.frame.minX, "siblings don't overlap")
        XCTAssertEqual(layout.lines.map(\.kind), [.push, .fullScreen])
    }

    func testWideRowsWrapInsteadOfScrollingSideways() {
        let map = graph([
            (.root, "Home"),
            (.sheet, "A"), (.dismiss, "A"), (.sheet, "B"), (.dismiss, "B"), (.sheet, "C"),
        ])
        let layout = MapLayout(graph: map, section: "Home", width: 390)
        for box in layout.boxes {
            XCTAssertGreaterThanOrEqual(box.frame.minX, 0)
            XCTAssertLessThanOrEqual(box.frame.maxX, 390)
        }
        XCTAssertEqual(Set(layout.boxes.map(\.frame.minY)).count, 3, "Home, then A B, then C")
    }

    /// Opens and closes each screen in turn, with the screens it opens inside.
    private func menu(_ screens: [(String, [String])]) -> ScreenGraph {
        graph([(.root, "Menu")] + screens.flatMap { name, inside in
            [(.push, name)] + inside.flatMap { [(.push, $0), (.pop, $0)] } + [(.pop, name)]
        })
    }

    /// Lines leave at the bottom of a box, run down, and bend right above the box they lead to.
    private func assertNoLineCrossesABox(_ layout: MapLayout, file: StaticString = #filePath, line: UInt = #line) {
        for drawn in layout.lines {
            for box in layout.boxes where box.frame.minX < drawn.from.x && drawn.from.x < box.frame.maxX {
                XCTAssertFalse(box.frame.minY >= drawn.from.y && box.frame.maxY < drawn.to.y,
                               "a line runs through \(box.name)", file: file, line: line)
            }
        }
        for (index, box) in layout.boxes.enumerated() {
            for other in layout.boxes[(index + 1)...] {
                XCTAssertFalse(box.frame.intersects(other.frame), "\(box.name) is over \(other.name)", file: file, line: line)
            }
        }
    }

    func testLinesNeverRunThroughBoxes() {
        let big = menu([("A", ["A1"]), ("B", []), ("C", ["C1", "C2", "C3"]), ("D", []), ("E", ["E1"]), ("F", []), ("G", [])])
        for width in [320.0, 390, 1024] {
            let layout = MapLayout(graph: big, section: "Menu", width: width)
            assertNoLineCrossesABox(layout)
            XCTAssertEqual(Set(layout.boxes.map(\.name)).count, 13, "every screen is there")
            XCTAssertEqual(layout.boxes.filter { !$0.isRepeat }.count, 13, "once")
            XCTAssertEqual(Set(layout.boxes.map(\.id)).count, layout.boxes.count)
        }
    }

    func testAnyOrderOfScreensGivesACleanMap() {
        var random = SeededRandom(state: 7)
        let kinds: [ScreenEvent.Kind] = [.push, .push, .push, .sheet, .fullScreen, .pop, .dismiss, .reappear, .tab]
        for _ in 0..<200 {
            var map = graph([(.root, "S0")])
            for _ in 0..<Int.random(in: 1...60, using: &random) {
                let kind = kinds.randomElement(using: &random)!
                let leaving = kind == .pop || kind == .dismiss
                let screen = leaving ? map.current! : "S\(Int.random(in: 0..<25, using: &random))"
                map.add(ScreenEvent(screen: screen, kind: kind))
            }
            var drawn: [String] = []
            for section in map.sections {
                let layout = MapLayout(graph: map, section: section, width: 390)
                assertNoLineCrossesABox(layout)
                XCTAssertEqual(Set(layout.boxes.map(\.id)).count, layout.boxes.count)
                drawn += layout.boxes.filter { !$0.isRepeat }.map(\.name)
            }
            XCTAssertEqual(drawn.sorted(), map.nodes.map(\.name).sorted(), "every screen is on the map once")
        }
    }

    func testScreensWithMoreBelowStartTheirOwnPart() {
        let layout = MapLayout(graph: menu([("A", ["A1", "A2"]), ("B", []), ("C", ["C1"])]), section: "Menu", width: 390)
        XCTAssertEqual(layout.boxes.map(\.name), ["Menu", "A", "B", "C", "C1", "A", "A1", "A2"])
        XCTAssertEqual(layout.boxes.filter(\.isRepeat).map(\.name), ["A"])
        XCTAssertEqual(layout.lines.count, 6, "one line for each opened screen, none to the repeated one")
    }

    func testTwoStraightPathsSitNextToEachOther() {
        let layout = MapLayout(graph: menu([("A", ["A1"]), ("B", ["B1"])]), section: "Menu", width: 390)
        XCTAssertEqual(layout.boxes.map(\.name), ["Menu", "A", "B", "A1", "B1"])
        XCTAssertEqual(layout.boxes[1].frame.midX, layout.boxes[3].frame.midX)
        assertNoLineCrossesABox(layout)
    }

    func testOnlyThePickedTabIsDrawn() {
        let map = graph([(.root, "Home"), (.push, "Article"), (.tab, "Inbox"), (.push, "Message")])
        let layout = MapLayout(graph: map, section: "Inbox", width: 390)
        XCTAssertEqual(layout.boxes.map(\.name), ["Inbox", "Message"])
    }

    func testVisitCountsComeFromTheGraph() {
        let map = graph([(.root, "Home"), (.push, "A"), (.pop, "A"), (.push, "A")])
        XCTAssertEqual(MapLayout(graph: map, section: "Home", width: 390).boxes.last?.visits, 2)
    }

    func testUnknownSectionIsEmpty() {
        let layout = MapLayout(graph: graph([(.root, "Home")]), section: "Nope", width: 390)
        XCTAssertTrue(layout.boxes.isEmpty)
        XCTAssertEqual(layout.height, 0)
    }

    @MainActor
    func testButtonNeverTakesTheKeyboardFromTheApp() {
        let button = SpyfyWindow(frame: .zero)
        button.touchArea = { .zero }
        XCTAssertFalse(button.canBecomeKey)
        XCTAssertTrue(SpyfyWindow(frame: .zero).canBecomeKey, "the map needs it for search")
    }

    func testButtonSnapsToNearestSideInsideSafeArea() {
        let bounds = CGRect(x: 0, y: 0, width: 390, height: 844)
        let insets = UIEdgeInsets(top: 47, left: 0, bottom: 34, right: 0)
        let size = CGSize(width: 56, height: 56)
        let left = ButtonPosition.snapped(CGPoint(x: 100, y: 400), size: size, in: bounds, insets: insets)
        XCTAssertEqual(left, CGPoint(x: 40, y: 400))
        let topRight = ButtonPosition.snapped(CGPoint(x: 300, y: -50), size: size, in: bounds, insets: insets)
        XCTAssertEqual(topRight, CGPoint(x: 350, y: 87))
    }

    @MainActor
    func testScreensInSpyfyWindowAreSkipped() {
        let window = SpyfyWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        let own = UIViewController()
        window.rootViewController = own
        window.isHidden = false
        XCTAssertTrue(ScreenTracker.isSpyfy(own))
        XCTAssertFalse(ScreenTracker.isSpyfy(UIViewController()))
        window.isHidden = true
    }
}

/// The same numbers on every run, so a failure can be repeated.
private struct SeededRandom: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return state ^ (state >> 33)
    }
}
