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
        XCTAssertTrue(ScreenDetector.isScreen(guide))
        XCTAssertFalse(ScreenDetector.isScreen(pager), "the pager is a part of it")

        let own = GuidePager(transitionStyle: .scroll, navigationOrientation: .horizontal)
        let stack = UINavigationController(rootViewController: own)
        XCTAssertTrue(ScreenDetector.isScreen(own))
        withExtendedLifetime(stack) {}
    }

    func testPlainControllerIsScreen() {
        XCTAssertTrue(ScreenDetector.isScreen(UIViewController()))
    }

    func testControllerInsideNavigationIsScreen() {
        let page = UIViewController()
        _ = UINavigationController(rootViewController: page)
        XCTAssertTrue(ScreenDetector.isScreen(page))
    }

    func testContainersAreNotScreens() {
        XCTAssertFalse(ScreenDetector.isScreen(UINavigationController()))
        XCTAssertFalse(ScreenDetector.isScreen(UITabBarController()))
    }

    func testWrapperAroundNavigationIsNotScreen() {
        // Like SwiftUI's `TabHostingController`, which holds a tab's navigation stack.
        let wrapper = UIViewController()
        let navigation = UINavigationController(rootViewController: UIViewController())
        wrapper.addChild(navigation)
        XCTAssertFalse(ScreenDetector.isScreen(wrapper))
    }

    func testWrapperAroundTabBarIsNotScreen() {
        // Like the app's root hosting controller when the app starts with a TabView.
        let root = UIViewController()
        root.addChild(UITabBarController())
        XCTAssertFalse(ScreenDetector.isScreen(root))
    }

    func testEmbeddedChildIsNotScreen() {
        let screen = UIViewController()
        let child = UIViewController()
        screen.addChild(child)
        XCTAssertFalse(ScreenDetector.isScreen(child))
        XCTAssertTrue(ScreenDetector.isScreen(screen))
    }

    func testAlertIsNotScreen() {
        XCTAssertFalse(ScreenDetector.isScreen(UIAlertController(title: "Hi", message: nil, preferredStyle: .alert)))
        XCTAssertFalse(ScreenDetector.isScreen(UIAlertController(title: nil, message: nil, preferredStyle: .actionSheet)))
    }

    func testUIKitsOwnControllersAreNotScreens() {
        XCTAssertFalse(ScreenDetector.isScreen(UIInputViewController()))
        XCTAssertFalse(ScreenDetector.isScreen(UIReferenceLibraryViewController(term: "word")))
        XCTAssertTrue(ScreenDetector.isScreen(UIViewController()), "a plain UIViewController can be an app screen")
    }

    func testUIKitsOwnWindowsHoldNoScreens() throws {
        let snapshot = try XCTUnwrap(NSClassFromString("_UISnapshotWindow") as? UIWindow.Type)
        XCTAssertTrue(ScreenDetector.isSystemWindow(snapshot))
        XCTAssertFalse(ScreenDetector.isSystemWindow(UIWindow.self))
        XCTAssertFalse(ScreenDetector.isSystemWindow(AppWindow.self))
    }

    func testPartsOfApplesScreensAreNotScreens() {
        XCTAssertTrue(ScreenDetector.isFromAppleFramework(QLPreviewController.self))
        XCTAssertFalse(ScreenDetector.isFromAppleFramework(UIViewController.self), "UIKit holds app screens")
        XCTAssertFalse(ScreenDetector.isFromAppleFramework(UIHostingController<EmptyView>.self), "so does SwiftUI")
        XCTAssertFalse(ScreenDetector.isFromAppleFramework(AppWindow.self))

        // QuickLook puts its own navigation stack inside the preview, starting with a placeholder.
        let preview = QLPreviewController()
        let placeholder = UIViewController()
        let inner = UINavigationController(rootViewController: placeholder)
        preview.addChild(inner)
        inner.didMove(toParent: preview)
        _ = UINavigationController(rootViewController: preview)

        XCTAssertTrue(ScreenDetector.isScreen(preview), "the preview itself is a screen")
        XCTAssertFalse(ScreenDetector.isScreen(placeholder), "what QuickLook builds inside is part of it")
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

        XCTAssertTrue(ScreenDetector.isScreen(screen))
        XCTAssertFalse(ScreenDetector.isScreen(page), "a page inside a screen is part of it")
    }

    func testTabsOfTheAppStayScreens() {
        // The app's own tab bar inside a navigation stack, with a stack per tab.
        let tabs = UITabBarController()
        let home = UIViewController()
        tabs.viewControllers = [UINavigationController(rootViewController: home)]
        _ = UINavigationController(rootViewController: tabs)
        XCTAssertTrue(ScreenDetector.isScreen(home))
    }
}

private final class AppWindow: UIWindow {}

private final class GuideScreen: UIViewController {}
private final class GuidePager: UIPageViewController {}
