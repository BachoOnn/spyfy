//
//  ScreenDetectionTests.swift
//  SpyfyTests
//
//  Created by BOniani on 21/12/2026.
//

import UIKit
import XCTest
@testable import Spyfy

@MainActor
final class ScreenDetectionTests: XCTestCase {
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
}

private final class AppWindow: UIWindow {}
