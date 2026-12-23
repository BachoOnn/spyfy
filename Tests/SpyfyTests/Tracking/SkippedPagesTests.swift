//
//  SkippedPagesTests.swift
//  SpyfyTests
//
//  Created by BOniani on 22/12/2026.
//

import SwiftUI
import UIKit
import XCTest
@testable import Spyfy

/// UIKit doesn't report a page that is covered before it finishes appearing.
@MainActor
final class SkippedPagesTests: XCTestCase {
    private let shop = ShopPage()
    private let profile = ProfilePage()
    private let tabs = UITabBarController()
    private var tracker: ScreenTracker!

    override func setUp() async throws {
        tracker = ScreenTracker()
        tracker.logsToConsole = false
        tabs.viewControllers = [shop, profile].map { UINavigationController(rootViewController: $0) }
    }

    private var log: [String] {
        tracker.events.map { "\($0.kind.rawValue) \($0.screen)" }
    }

    func testPushRightAfterSwitchingTabKeepsTheTabsFirstScreen() {
        tracker.didAppear(shop)
        tabs.selectedIndex = 1
        let tracking = TrackingPage()
        profile.navigationController?.viewControllers.append(tracking)
        tracker.didAppear(tracking)

        XCTAssertEqual(log, ["root ShopPage", "tab ProfilePage", "push TrackingPage"])
        XCTAssertEqual(tracker.graph.sections, ["ShopPage", "ProfilePage"])
        XCTAssertEqual(tracker.graph.opener(of: "TrackingPage")?.screen, "ProfilePage")
        XCTAssertEqual(tracker.graph.current, "TrackingPage")
    }

    func testPushRightAfterReturningToTabStartsFromItsLastScreen() {
        tracker.didAppear(shop)
        tabs.selectedIndex = 1
        tracker.didAppear(profile)
        tabs.selectedIndex = 0
        tracker.didAppear(shop)
        tabs.selectedIndex = 1
        let tracking = TrackingPage()
        profile.navigationController?.viewControllers.append(tracking)
        tracker.didAppear(tracking)

        XCTAssertEqual(log.suffix(2), ["tab ProfilePage", "push TrackingPage"])
        XCTAssertEqual(tracker.graph.opener(of: "TrackingPage")?.screen, "ProfilePage")
        XCTAssertEqual(tracker.graph.node("ProfilePage")?.visits, 1, "returning to a tab isn't a new visit")
    }

    func testReturningToTabOnDeepPageIsOnlyATabSwitch() {
        let tracking = TrackingPage()
        tracker.didAppear(shop)
        tabs.selectedIndex = 1
        tracker.didAppear(profile)
        profile.navigationController?.viewControllers.append(tracking)
        tracker.didAppear(tracking)
        tabs.selectedIndex = 0
        tracker.didAppear(shop)
        tabs.selectedIndex = 1
        tracker.didAppear(tracking)

        XCTAssertEqual(log.suffix(2), ["tab ShopPage", "tab TrackingPage"])
    }

    func testStackSetWithSeveralPagesListsThemAll() {
        let stack = UINavigationController()
        let tracking = TrackingPage()
        stack.viewControllers = [shop, profile, tracking]
        tracker.didAppear(tracking)

        XCTAssertEqual(log, ["root ShopPage", "push ProfilePage", "push TrackingPage"])
    }

    func testBackSwipeLetGoHalfwayIsNotASecondVisit() {
        let tracking = SwipedPage()
        tracker.didAppear(shop)
        shop.navigationController?.viewControllers.append(tracking)
        tracker.didDisappear(shop)
        tracker.didAppear(tracking)
        // Let go halfway: UIKit reports it again, still as moving onto the stack.
        tracker.didAppear(tracking)
        XCTAssertEqual(log, ["root ShopPage", "push SwipedPage"])

        // UIKit keeps both flags on after that, but another page only covers this one.
        let details = ProfilePage()
        shop.navigationController?.viewControllers.append(details)
        tracker.didDisappear(tracking)
        tracker.didAppear(details)
        XCTAssertEqual(log.suffix(2), ["push SwipedPage", "push ProfilePage"])
        XCTAssertEqual(tracker.graph.opener(of: "ProfilePage")?.screen, "SwipedPage")

        shop.navigationController?.viewControllers.removeLast()
        tracker.didAppear(tracking)
        XCTAssertEqual(log.last, "reappear SwipedPage")

        // Popped for real, then the same page pushed again.
        shop.navigationController?.viewControllers.removeLast()
        tracker.didDisappear(tracking)
        XCTAssertEqual(log.last, "pop SwipedPage")
        shop.navigationController?.viewControllers.append(tracking)
        tracker.didAppear(tracking)
        XCTAssertEqual(log.last, "push SwipedPage")
    }

    func testSheetClosedWhileItsStackIsEmptiedIsADismiss() async throws {
        let stack = ClosingStack()
        let tracking = TrackingPage()
        tracker.didAppear(shop)
        stack.viewControllers = [profile, tracking]
        tracker.didAppear(tracking)
        // UIKit only says that the stack left, nothing about the page in it.
        stack.viewControllers = [profile]
        tracker.didDisappear(stack)
        try await Task.sleep(nanoseconds: 50_000_000)
        XCTAssertEqual(log.last, "dismiss TrackingPage")

        // Said once only, and not at all for a screen shown somewhere else.
        let count = tracker.events.count
        tracker.didDisappear(stack)
        tracker.didAppear(shop)
        tracker.didDisappear(stack)
        try await Task.sleep(nanoseconds: 50_000_000)
        XCTAssertFalse(tracker.events[count...].contains { $0.kind == .dismiss })
    }

    func testTabsInsideAFullScreenAreNotTheAppsTabBar() {
        tabs.viewControllers?.enumerated().forEach { $1.tabBarItem = UITabBarItem(title: "Tab\($0)", image: nil, tag: $0) }
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = tabs
        window.isHidden = false
        defer { window.isHidden = true }
        tracker.didAppear(shop)
        let inner = UITabBarController()
        let tracking = TrackingPage()
        inner.viewControllers = [tracking]
        tracker.didAppear(tracking)
        XCTAssertEqual(tracker.tabs.map(\.title), ["Tab0", "Tab1"])
        XCTAssertNil(tracker.tabIndex["TrackingPage"])
        XCTAssertEqual(log.last, "tab TrackingPage")
    }

    func testTabsInASheetAreNotTheAppsTabBarEither() async throws {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let home = ProfilePage()
        window.rootViewController = home
        window.isHidden = false
        defer { window.isHidden = true }
        tracker.didAppear(home)
        tabs.modalPresentationStyle = .pageSheet
        home.present(tabs, animated: false)
        try await Task.sleep(nanoseconds: 100_000_000)
        try XCTSkipIf(tabs.presentingViewController == nil, "needs a window that can present")
        tracker.didAppear(shop)
        XCTAssertTrue(tracker.tabs.isEmpty)
    }

    func testClosingAScreenGoesToTheOneReallyShown() {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = tabs
        window.isHidden = false
        defer { window.isHidden = true }
        let first = SwipedPage(), second = SwipedPage()
        tracker.didAppear(shop)
        // Two pages of the same kind: by name alone, leaving the second would go back to the shop.
        shop.navigationController?.viewControllers = [shop, first]
        tracker.didAppear(first)
        shop.navigationController?.viewControllers = [shop, first, second]
        tracker.didAppear(second)
        shop.navigationController?.viewControllers = [shop, first]
        tracker.didDisappear(second)
        XCTAssertEqual(tracker.graph.current, "SwipedPage")
    }

    func testPushedScreenHangsUnderThePageBelowIt() {
        let tracking = TrackingPage(), sheet = SwipedPage()
        tracker.didAppear(shop)
        tracker.didAppear(sheet)
        shop.navigationController?.viewControllers = [shop, tracking]
        tracker.didAppear(tracking)
        XCTAssertEqual(tracker.graph.opener(of: "TrackingPage")?.screen, "ShopPage", "not the screen shown in between")
    }

    func testSkippedSwiftUIPageDoesNotTakeTheTagOfTheScreenAboveIt() {
        let first = UIHostingController(rootView: Text("No name"))
        let second = UIHostingController(rootView: Text("Tagged"))
        let stack = UINavigationController()
        stack.viewControllers = [first, second]
        tracker.tag("DetailsView")
        tracker.didAppear(second)

        XCTAssertEqual(tracker.events.map(\.screen), ["DetailsView"])
    }
}

private final class ShopPage: UIViewController {}
private final class ProfilePage: UIViewController {}
private final class TrackingPage: UIViewController {}
private final class SwipedPage: UIViewController {
    override var isMovingToParent: Bool { true }
    override var isMovingFromParent: Bool { true }
}
private final class ClosingStack: UINavigationController {
    override var isBeingDismissed: Bool { true }
}
