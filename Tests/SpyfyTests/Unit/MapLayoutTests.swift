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
