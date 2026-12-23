//
//  ExplainTests.swift
//  SpyfyTests
//
//  Created by BOniani on 21/12/2026.
//

import UIKit
import XCTest
@testable import Spyfy

final class ExplainTests: XCTestCase {
    private func graph(_ steps: [(ScreenEvent.Kind, String)]) -> ScreenGraph {
        ScreenGraph(events: steps.map { ScreenEvent(screen: $0.1, kind: $0.0) })
    }

    private let app: [(ScreenEvent.Kind, String)] = [
        (.root, "HomeView"), (.push, "ArticleView"), (.sheet, "ReplyComposer"), (.dismiss, "ReplyComposer"),
        (.pop, "ArticleView"), (.reappear, "HomeView"), (.push, "ArticleView"),
        (.tab, "InboxView"), (.fullScreen, "ReaderView"),
    ]

    func testPathRunsFromTheTabsFirstScreen() {
        XCTAssertEqual(graph(app).path(to: "ReplyComposer"), [
            .init(name: "HomeView", kind: .root),
            .init(name: "ArticleView", kind: .push),
            .init(name: "ReplyComposer", kind: .sheet),
        ])
        XCTAssertEqual(graph(app).path(to: "InboxView"), [.init(name: "InboxView", kind: .root)])
        XCTAssertTrue(graph(app).path(to: "Nope").isEmpty)
    }

    func testPushedExplanation() {
        XCTAssertEqual(
            graph(app).explanation(of: "ArticleView", tab: "Home"),
            "It was pushed from HomeView, inside the Home tab. The back button takes you back to HomeView. It was opened 2 times."
        )
    }

    func testSheetAndFullScreenExplanations() {
        let map = graph(app)
        XCTAssertEqual(
            map.explanation(of: "ReplyComposer", tab: nil),
            "It slid up as a sheet over ArticleView. Swipe it down or tap a close button to go back to ArticleView. It was opened once."
        )
        XCTAssertTrue(map.explanation(of: "ReaderView", tab: "Inbox").hasPrefix("It covered the whole screen, opened from InboxView, inside the Inbox tab."))
    }

    func testExplanationNamesTheOtherScreensThatOpenIt() {
        let map = graph(app + [(.reappear, "InboxView"), (.push, "ArticleView")])
        XCTAssertTrue(map.explanation(of: "ArticleView", tab: nil)
            .hasSuffix("It was opened 3 times. It was also opened from InboxView."))
    }

    func testFirstScreenExplanations() {
        let map = graph(app)
        XCTAssertEqual(map.explanation(of: "HomeView", tab: "Home"),
                       "This is the first screen your app showed, in the Home tab. It was opened once.")
        XCTAssertEqual(map.explanation(of: "InboxView", tab: "Inbox"),
                       "This is the first screen of the Inbox tab. Tap Inbox in the tab bar to get here. It was opened once.")
    }

    func testSearchIgnoresCaseAndPutsPrefixMatchesFirst() {
        let map = graph(app)
        XCTAssertEqual(map.search("re").map(\.name), ["ReplyComposer", "ReaderView"])
        XCTAssertEqual(map.search("VIEW").map(\.name), ["HomeView", "ArticleView", "InboxView", "ReaderView"])
        XCTAssertTrue(map.search("  ").isEmpty)
        XCTAssertTrue(map.search("zzz").isEmpty)
    }

    func testTabsFirstScreenStaysOnTopWhenOpenedAgainFromBelow() {
        let map = graph([(.root, "Home"), (.push, "Article"), (.push, "Home")])
        XCTAssertNil(map.opener(of: "Home"))
        XCTAssertEqual(map.path(to: "Article").map(\.name), ["Home", "Article"])
    }

    @MainActor
    func testShakeSwapOnlyChangesWindows() {
        _ = ShakeSwizzle.install
        // A view controller still uses UIResponder's own motionEnded, so this must not crash.
        UIViewController().motionEnded(.motionShake, with: nil)
        UIView().motionEnded(.remoteControlBeginSeekingForward, with: nil)
        XCTAssertTrue(UIWindow().responds(to: #selector(UIWindow.spyfy_motionEnded(_:with:))))
    }

    @MainActor
    func testVoiceOverCountsOpensInPlainWords() {
        XCTAssertEqual(ScreenBox.spoken(name: "Inbox", kind: .push, visits: 1, isCurrent: false), "Inbox, pushed, opened once")
        XCTAssertEqual(ScreenBox.spoken(name: "Home", kind: .root, visits: 3, isCurrent: true), "Home, first screen, opened 3 times, you are here")
    }
}
