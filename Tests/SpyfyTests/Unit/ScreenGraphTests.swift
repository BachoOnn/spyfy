//
//  ScreenGraphTests.swift
//  SpyfyTests
//
//  Created by BOniani on 21/12/2026.
//

import XCTest
@testable import Spyfy

final class ScreenGraphTests: XCTestCase {
    private func graph(_ steps: [(ScreenEvent.Kind, String)]) -> ScreenGraph {
        ScreenGraph(events: steps.map { ScreenEvent(screen: $0.1, kind: $0.0) })
    }

    private func edge(_ from: String, _ to: String, _ kind: ScreenEvent.Kind, _ count: Int = 1) -> ScreenGraph.Edge {
        ScreenGraph.Edge(from: from, to: to, kind: kind, count: count)
    }

    func testRootIsFirstNodeAndCurrent() {
        let map = graph([(.root, "Home")])
        XCTAssertEqual(map.nodes.map(\.name), ["Home"])
        XCTAssertEqual(map.sections, ["Home"])
        XCTAssertEqual(map.current, "Home")
        XCTAssertTrue(map.edges.isEmpty)
    }

    func testPushAddsEdgeFromCurrentScreen() {
        let map = graph([(.root, "Home"), (.push, "Article")])
        XCTAssertEqual(map.edges, [edge("Home", "Article", .push)])
        XCTAssertEqual(map.current, "Article")
        XCTAssertEqual(map.node("Article")?.section, "Home")
    }

    func testPopGoesBackAndRepeatVisitsCount() {
        let map = graph([
            (.root, "Home"), (.push, "Article"), (.pop, "Article"), (.reappear, "Home"),
            (.push, "Article"),
        ])
        XCTAssertEqual(map.edges, [edge("Home", "Article", .push, 2)])
        XCTAssertEqual(map.node("Article")?.visits, 2)
        XCTAssertEqual(map.node("Home")?.visits, 1, "coming back is not a visit")
    }

    func testPopWithoutReappearStillGoesBack() {
        let map = graph([(.root, "Home"), (.push, "Article"), (.pop, "Article")])
        XCTAssertEqual(map.current, "Home")
    }

    func testDismissWithoutReappearGoesBackToPresenter() {
        // SwiftUI logs no reappear for the screen under a sheet.
        let map = graph([(.root, "Home"), (.sheet, "Compose"), (.dismiss, "Compose"), (.push, "Article")])
        XCTAssertEqual(map.edges, [edge("Home", "Compose", .sheet), edge("Home", "Article", .push)])
    }

    func testReappearBeforeDismissKeepsScreenUnderneath() {
        // UIKit reports the screen underneath before the full screen's dismiss.
        let map = graph([(.root, "Inbox"), (.fullScreen, "Camera"), (.reappear, "Inbox"), (.dismiss, "Camera")])
        XCTAssertEqual(map.current, "Inbox")
    }

    func testDismissOfPresentedNavigationStackGoesBackToPresenter() {
        let map = graph([
            (.root, "Inbox"), (.sheet, "Filters"), (.push, "FilterDetail"), (.dismiss, "FilterDetail"),
        ])
        XCTAssertEqual(map.current, "Inbox")
        XCTAssertEqual(map.node("FilterDetail")?.section, "Inbox")
    }

    func testSharedSheetClosesToTheScreenThatOpenedItThisTime() {
        // The same sheet opened from two screens, as apps do with a date filter or a menu.
        let map = graph([
            (.root, "Home"), (.sheet, "Menu"), (.dismiss, "Menu"),
            (.tab, "Users"), (.sheet, "Menu"), (.dismiss, "Menu"),
            (.push, "UserDetails"),
        ])
        XCTAssertEqual(map.edges.last, edge("Users", "UserDetails", .push))
        XCTAssertEqual(map.node("UserDetails")?.section, "Users")
        XCTAssertEqual(map.opener(of: "Menu")?.screen, "Home", "it stays where it was first seen")
    }

    func testScreensOpeningEachOtherDontHangADismiss() {
        let map = graph([(.root, "Home"), (.push, "A"), (.push, "B"), (.push, "A"), (.dismiss, "A")])
        XCTAssertNotNil(map.current)
    }

    func testTabsMakeSectionsAndSwitchingBackIsNotAVisit() {
        let map = graph([
            (.root, "Home"), (.push, "Article"),
            (.tab, "Inbox"), (.push, "Message"),
            (.tab, "Article"),
        ])
        XCTAssertEqual(map.sections, ["Home", "Inbox"])
        XCTAssertEqual(map.node("Message")?.section, "Inbox")
        XCTAssertEqual(map.node("Article")?.visits, 1)
        XCTAssertEqual(map.current, "Article")
        XCTAssertFalse(map.edges.contains { $0.kind == .tab }, "tabs are sections, not edges")
    }

    func testSheetOpenedFromTabLivesInThatTab() {
        let map = graph([(.root, "Home"), (.tab, "Inbox"), (.sheet, "Filters")])
        XCTAssertEqual(map.node("Filters")?.section, "Inbox")
        XCTAssertEqual(map.edges, [edge("Inbox", "Filters", .sheet)])
    }

    func testSameScreenTwiceDoesNotLinkToItself() {
        let map = graph([(.root, "Home"), (.push, "Home")])
        XCTAssertTrue(map.edges.isEmpty)
    }

    func testDemoAppRun() {
        // The events the demo app logs in its autoplay run.
        let map = graph([
            (.root, "HomeView"), (.push, "ArticleView"), (.pop, "ArticleView"), (.reappear, "HomeView"),
            (.sheet, "ComposeView"), (.dismiss, "ComposeView"),
            (.fullScreen, "PlayerView"), (.dismiss, "PlayerView"),
            (.tab, "InboxViewController"), (.push, "MessageViewController"),
            (.pop, "MessageViewController"), (.reappear, "InboxViewController"),
            (.sheet, "FiltersViewController"), (.dismiss, "FiltersViewController"),
            (.fullScreen, "CameraViewController"), (.tab, "HomeView"), (.dismiss, "CameraViewController"),
        ])
        XCTAssertEqual(map.sections, ["HomeView", "InboxViewController"])
        XCTAssertEqual(map.edges, [
            edge("HomeView", "ArticleView", .push),
            edge("HomeView", "ComposeView", .sheet),
            edge("HomeView", "PlayerView", .fullScreen),
            edge("InboxViewController", "MessageViewController", .push),
            edge("InboxViewController", "FiltersViewController", .sheet),
            edge("InboxViewController", "CameraViewController", .fullScreen),
        ])
        XCTAssertEqual(map.current, "HomeView")
    }

    func testNewScreenAfterRootSwapStartsASection() {
        let map = graph([
            (.root, "Login"), (.push, "Code"),
            (.reappear, "Home"), (.push, "Article"),
        ])
        XCTAssertEqual(map.sections, ["Login", "Home"])
        XCTAssertEqual(map.node("Article")?.section, "Home")
        XCTAssertEqual(map.edges.last, edge("Home", "Article", .push))
        XCTAssertNil(map.opener(of: "Home"))
    }
}
