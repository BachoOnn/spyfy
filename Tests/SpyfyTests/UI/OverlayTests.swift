//
//  OverlayTests.swift
//  SpyfyTests
//
//  Created by BOniani on 23/12/2026.
//

import UIKit
import XCTest
@testable import Spyfy

final class OverlayTests: XCTestCase {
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
        XCTAssertTrue(ScreenDetector.isSpyfy(own))
        XCTAssertFalse(ScreenDetector.isSpyfy(UIViewController()))
        window.isHidden = true
    }
}
