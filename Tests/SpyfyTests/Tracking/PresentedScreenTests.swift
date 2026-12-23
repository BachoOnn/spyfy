//
//  PresentedScreenTests.swift
//  SpyfyTests
//
//  Created by BOniani on 23/12/2026.
//

import QuickLook
import SwiftUI
import XCTest
@testable import Spyfy

final class PresentedScreenTests: XCTestCase {
    @MainActor
    func testGenericHostingSubclassIsAHostAndShowsItsView() {
        let sheet = SheetHost(rootView: AnyView(PaymentView()).environment(\.locale, Locale(identifier: "en")))
        XCTAssertTrue(ScreenDetector.isHosting(sheet))
        XCTAssertFalse(ScreenDetector.isHosting(CardViewController()))
        XCTAssertEqual(ScreenNamer.swiftUIName(of: sheet), "PaymentView", "found inside AnyView in a subclass")

        // Presented inside a panel that holds it as its only child, as bottom sheet libraries do.
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let base = UIViewController()
        window.rootViewController = base
        window.isHidden = false
        defer { window.isHidden = true }
        let panel = SheetWrapper()
        panel.addChild(sheet)
        panel.view.addSubview(sheet.view)
        sheet.didMove(toParent: panel)
        base.present(panel, animated: false)
        XCTAssertTrue(ScreenDetector.wrappedContent(of: panel) === sheet)
        XCTAssertFalse(ScreenDetector.isScreen(sheet), "the panel is the screen, not its content")
        base.dismiss(animated: false)
    }

    @MainActor
    func testControllerAddedToTheWindowByHandIsNotAScreen() {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let root = UIViewController()
        window.rootViewController = root
        window.isHidden = false
        defer { window.isHidden = true }
        let floating = UIViewController()
        window.addSubview(floating.view)
        XCTAssertFalse(ScreenDetector.isScreen(floating))
        XCTAssertTrue(ScreenDetector.isScreen(root))

        let sheet = UIViewController()
        root.present(sheet, animated: false)
        XCTAssertTrue(ScreenDetector.isScreen(sheet))
        root.dismiss(animated: false)
    }

    @MainActor
    func testSwiftUICoverAroundApplesControllerIsNamedAfterIt() {
        // `.quickLookPreview` presents a hosting controller whose only child is the preview.
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let base = UIViewController()
        window.rootViewController = base
        window.isHidden = false
        defer { window.isHidden = true }

        let cover = UIHostingController(rootView: EmptyView())
        let preview = QLPreviewController()
        cover.addChild(preview)
        preview.didMove(toParent: cover)
        base.present(cover, animated: false)
        XCTAssertTrue(ScreenDetector.appleContent(of: cover) === preview)
        base.dismiss(animated: false)

        // Presented straight from UIKit, the preview is a screen even with its own stack inside.
        let direct = QLPreviewController()
        let inner = UINavigationController(rootViewController: UIViewController())
        direct.addChild(inner)
        inner.didMove(toParent: direct)
        base.present(direct, animated: false)
        XCTAssertTrue(ScreenDetector.isScreen(direct))
        XCTAssertFalse(ScreenDetector.isScreen(inner.viewControllers[0]))
        base.dismiss(animated: false)

        // An app's own helper child doesn't name a SwiftUI screen.
        let screen = UIHostingController(rootView: EmptyView())
        screen.addChild(CardViewController())
        base.present(screen, animated: false)
        XCTAssertNil(ScreenDetector.appleContent(of: screen))
        base.dismiss(animated: false)
    }

    @MainActor
    func testPresentedWrapperIsNamedAfterItsOnlyChild() {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let base = UIViewController()
        window.rootViewController = base
        window.isHidden = false
        defer { window.isHidden = true }

        let wrapper = SheetWrapper()
        let card = CardViewController()
        wrapper.addChild(card)
        wrapper.view.addSubview(card.view)
        card.didMove(toParent: wrapper)
        XCTAssertNil(ScreenDetector.wrappedContent(of: wrapper), "not presented yet")

        base.present(wrapper, animated: false)
        XCTAssertTrue(ScreenDetector.wrappedContent(of: wrapper) === card)

        // A wrapper holding more than one child is a screen of its own.
        wrapper.addChild(UIViewController())
        XCTAssertNil(ScreenDetector.wrappedContent(of: wrapper))
        base.dismiss(animated: false)
    }

    @MainActor
    func testDisappearBeforeAnyAppearIsIgnored() {
        let tracker = ScreenTracker()
        tracker.logsToConsole = false
        let splash = CardViewController()
        tracker.didDisappear(splash)
        XCTAssertTrue(tracker.events.isEmpty)
        tracker.didAppear(splash)
        XCTAssertEqual(tracker.events.map(\.kind), [.root], "its first appear is still the app's first screen")
    }
}
