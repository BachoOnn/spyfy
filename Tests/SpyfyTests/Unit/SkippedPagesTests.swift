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
