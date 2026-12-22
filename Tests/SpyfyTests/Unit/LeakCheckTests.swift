//
//  LeakCheckTests.swift
//  SpyfyTests
//
//  Created by BOniani on 22/12/2026.
//

import SwiftUI
import XCTest
@testable import Spyfy

@MainActor
final class LeakCheckTests: XCTestCase {
    /// Stands in for whatever keeps a leaking screen alive.
    private var held: [UIViewController] = []

    private func wait(_ seconds: TimeInterval = 0.15) async {
        try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
    }

    func testScreenStillInMemoryIsALeak() async {
        let check = LeakCheck(delay: 0.05)
        let screen = UIViewController()
        held = [screen]
        check.appeared(screen, name: "ChatView")
        check.left(screen, dismissed: false)
        XCTAssertTrue(check.counts.isEmpty, "it gets a moment to go away")
        await wait()
        XCTAssertEqual(check.counts, ["ChatView": 1])
    }

    func testReleasedScreenIsNotALeak() async {
        let check = LeakCheck(delay: 0.05)
        weak var released: UIViewController?
        autoreleasepool {
            let screen = UIViewController()
            released = screen
            check.appeared(screen, name: "ChatView")
            check.left(screen, dismissed: false)
        }
        XCTAssertNil(released, "the check doesn't hold the screen")
        await wait()
        XCTAssertTrue(check.counts.isEmpty)
    }

    func testLeakIsOverWhenReleasedLateOrShownAgain() async {
        let check = LeakCheck(delay: 0.05)
        var changes: [String] = []
        check.onChange = { changes.append("\($0) \($1)") }
        let kept = UIViewController()
        check.appeared(kept, name: "Kept")
        check.left(kept, dismissed: false)
        autoreleasepool {
            let slow = UIViewController()
            held = [slow]
            check.appeared(slow, name: "Slow")
            check.left(slow, dismissed: false)
        }
        await wait()
        XCTAssertEqual(check.counts, ["Kept": 1, "Slow": 1])

        held = []
        await wait(0.05)
        XCTAssertEqual(check.counts, ["Kept": 1])
        check.appeared(kept, name: "Kept")
        XCTAssertTrue(check.counts.isEmpty)
        XCTAssertEqual(changes, ["Kept true", "Slow true", "Slow false", "Kept false"])
    }

    func testEveryCopyIsCounted() async {
        let check = LeakCheck(delay: 0.05)
        held = [UIViewController(), UIViewController()]
        for screen in held {
            check.appeared(screen, name: "ChatView")
            check.left(screen, dismissed: false)
        }
        await wait()
        XCTAssertEqual(check.counts, ["ChatView": 2])
    }

    func testPagesSkippedOnTheWayBackAreChecked() async {
        // Back to the first page from the third: UIKit only tells the third that it left.
        let check = LeakCheck(delay: 0.05)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let pages = (0..<3).map { _ in UIViewController() }
        let stack = UINavigationController()
        window.rootViewController = stack
        window.isHidden = false
        defer { window.isHidden = true }
        stack.viewControllers = pages
        for (index, page) in pages.enumerated() { check.appeared(page, name: "Page\(index)") }
        held = pages

        stack.popToRootViewController(animated: false)
        check.left(pages[2], dismissed: false)
        await wait()
        XCTAssertEqual(check.counts, ["Page1": 1, "Page2": 1], "the first page is still in the stack")
    }

    func testReplacedPageIsChecked() async {
        let check = LeakCheck(delay: 0.05)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let pages = [UIViewController(), UIViewController()]
        let stack = UINavigationController()
        window.rootViewController = stack
        window.isHidden = false
        defer { window.isHidden = true }
        stack.viewControllers = pages
        for (index, page) in pages.enumerated() { check.appeared(page, name: "Page\(index)") }
        held = pages

        check.covered(pages[1])
        await wait()
        XCTAssertTrue(check.counts.isEmpty, "still in the stack, only covered")

        stack.setViewControllers([pages[0], UIViewController()], animated: false)
        check.covered(pages[1])
        await wait()
        XCTAssertEqual(check.counts, ["Page1": 1])
    }

    func testPagesInAClosedSheetAreChecked() async {
        let check = LeakCheck(delay: 0.05)
        let pages = [UIViewController(), UIViewController()]
        let stack = UINavigationController()
        stack.viewControllers = pages
        for (index, page) in pages.enumerated() { check.appeared(page, name: "Page\(index)") }
        check.left(pages[1], dismissed: true)
        await wait()
        XCTAssertEqual(check.counts, ["Page0": 1, "Page1": 1])
        withExtendedLifetime(stack) {}
    }

    func testScreenInsideABottomSheetWrapperIsChecked() async {
        let check = LeakCheck(delay: 0.05)
        let wrapper = UIViewController()
        let content = UIViewController()
        wrapper.addChild(content)
        check.appeared(content, name: "AmountView")
        check.left(wrapper, dismissed: true)
        await wait()
        XCTAssertEqual(check.counts, ["AmountView": 1])
    }

    func testTrackerMarksThePoppedScreen() async {
        let tracker = ScreenTracker(leakCheck: LeakCheck(delay: 0.05))
        tracker.logsToConsole = false
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let home = HomeScreen()
        let chat = ChatScreen()
        let stack = UINavigationController(rootViewController: home)
        window.rootViewController = stack
        window.isHidden = false
        defer { window.isHidden = true }
        tracker.didAppear(home)
        stack.pushViewController(chat, animated: false)
        tracker.didAppear(chat)
        XCTAssertTrue(tracker.leaks.isEmpty)

        chat.leaving = true
        stack.popViewController(animated: false)
        tracker.didDisappear(chat)
        await wait()
        XCTAssertEqual(tracker.leaks, ["ChatScreen": 1])
    }

    func testExplanationSaysWhatHappened() {
        XCTAssertTrue(ScreenGraph.leakExplanation(of: "ChatView", copies: 1).contains("it is still in memory"))
        XCTAssertTrue(ScreenGraph.leakExplanation(of: "ChatView", copies: 3).contains("3 copies"))
        XCTAssertEqual(ScreenBox.spoken(name: "Chat", kind: .push, visits: 1, isCurrent: false, isLeaking: true),
                       "Chat, pushed, opened once, didn't close")
    }
}

private final class HomeScreen: UIViewController {}

private final class ChatScreen: UIViewController {
    var leaving = false
    override var isMovingFromParent: Bool { leaving }
}
