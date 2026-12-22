//
//  ScreenDetectionTests.swift
//  SpyfyTests
//
//  Created by BOniani on 21/12/2026.
//

import QuickLook
import SwiftUI
import UIKit
import XCTest
@testable import Spyfy

@MainActor
final class ScreenDetectionTests: XCTestCase {
    @MainActor
    func testScreenWithPagesInsideIsAScreen() {
        let guide = GuideScreen()
        let pager = UIPageViewController(transitionStyle: .scroll, navigationOrientation: .horizontal)
        guide.addChild(pager)
        XCTAssertTrue(ScreenTracker.isScreen(guide))
        XCTAssertFalse(ScreenTracker.isScreen(pager), "the pager is a part of it")

        let own = GuidePager(transitionStyle: .scroll, navigationOrientation: .horizontal)
        let stack = UINavigationController(rootViewController: own)
        XCTAssertTrue(ScreenTracker.isScreen(own))
        withExtendedLifetime(stack) {}
    }

    func testPlainControllerIsScreen() {
        XCTAssertTrue(ScreenTracker.isScreen(UIViewController()))
    }

    func testControllerInsideNavigationIsScreen() {
        let page = UIViewController()
        _ = UINavigationController(rootViewController: page)
        XCTAssertTrue(ScreenTracker.isScreen(page))
    }

    func testContainersAreNotScreens() {
        XCTAssertFalse(ScreenTracker.isScreen(UINavigationController()))
        XCTAssertFalse(ScreenTracker.isScreen(UITabBarController()))
    }

    func testWrapperAroundNavigationIsNotScreen() {
        // Like SwiftUI's `TabHostingController`, which holds a tab's navigation stack.
        let wrapper = UIViewController()
        let navigation = UINavigationController(rootViewController: UIViewController())
        wrapper.addChild(navigation)
        XCTAssertFalse(ScreenTracker.isScreen(wrapper))
    }

    func testWrapperAroundTabBarIsNotScreen() {
        // Like the app's root hosting controller when the app starts with a TabView.
        let root = UIViewController()
        root.addChild(UITabBarController())
        XCTAssertFalse(ScreenTracker.isScreen(root))
    }

    func testEmbeddedChildIsNotScreen() {
        let screen = UIViewController()
        let child = UIViewController()
        screen.addChild(child)
        XCTAssertFalse(ScreenTracker.isScreen(child))
        XCTAssertTrue(ScreenTracker.isScreen(screen))
    }

    func testAlertIsNotScreen() {
        XCTAssertFalse(ScreenTracker.isScreen(UIAlertController(title: "Hi", message: nil, preferredStyle: .alert)))
        XCTAssertFalse(ScreenTracker.isScreen(UIAlertController(title: nil, message: nil, preferredStyle: .actionSheet)))
    }

    func testUIKitsOwnControllersAreNotScreens() {
        XCTAssertFalse(ScreenTracker.isScreen(UIInputViewController()))
        XCTAssertFalse(ScreenTracker.isScreen(UIReferenceLibraryViewController(term: "word")))
        XCTAssertTrue(ScreenTracker.isScreen(UIViewController()), "a plain UIViewController can be an app screen")
    }

    func testUIKitsOwnWindowsHoldNoScreens() throws {
        let snapshot = try XCTUnwrap(NSClassFromString("_UISnapshotWindow") as? UIWindow.Type)
        XCTAssertTrue(ScreenTracker.isSystemWindow(snapshot))
        XCTAssertFalse(ScreenTracker.isSystemWindow(UIWindow.self))
        XCTAssertFalse(ScreenTracker.isSystemWindow(AppWindow.self))
    }

    func testPartsOfApplesScreensAreNotScreens() {
        XCTAssertTrue(ScreenTracker.isFromAppleFramework(QLPreviewController.self))
        XCTAssertFalse(ScreenTracker.isFromAppleFramework(UIViewController.self), "UIKit holds app screens")
        XCTAssertFalse(ScreenTracker.isFromAppleFramework(UIHostingController<EmptyView>.self), "so does SwiftUI")
        XCTAssertFalse(ScreenTracker.isFromAppleFramework(AppWindow.self))

        // QuickLook puts its own navigation stack inside the preview, starting with a placeholder.
        let preview = QLPreviewController()
        let placeholder = UIViewController()
        let inner = UINavigationController(rootViewController: placeholder)
        preview.addChild(inner)
        inner.didMove(toParent: preview)
        _ = UINavigationController(rootViewController: preview)

        XCTAssertTrue(ScreenTracker.isScreen(preview), "the preview itself is a screen")
        XCTAssertFalse(ScreenTracker.isScreen(placeholder), "what QuickLook builds inside is part of it")
    }

    func testScreenWithTabsInsideIsOneScreen() {
        // A pushed screen whose view has its own TabView, such as segmented pages.
        let pages = UITabBarController()
        let page = UIViewController()
        pages.viewControllers = [page, UIViewController()]
        let screen = UIViewController()
        screen.addChild(pages)
        pages.didMove(toParent: screen)
        _ = UINavigationController(rootViewController: screen)

        XCTAssertTrue(ScreenTracker.isScreen(screen))
        XCTAssertFalse(ScreenTracker.isScreen(page), "a page inside a screen is part of it")
    }

    func testTabsOfTheAppStayScreens() {
        // The app's own tab bar inside a navigation stack, with a stack per tab.
        let tabs = UITabBarController()
        let home = UIViewController()
        tabs.viewControllers = [UINavigationController(rootViewController: home)]
        _ = UINavigationController(rootViewController: tabs)
        XCTAssertTrue(ScreenTracker.isScreen(home))
    }
}

private final class AppWindow: UIWindow {}

private final class GuideScreen: UIViewController {}
private final class GuidePager: UIPageViewController {}
