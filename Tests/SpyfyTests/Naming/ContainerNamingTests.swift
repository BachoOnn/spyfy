//
//  ContainerNamingTests.swift
//  SpyfyTests
//
//  Created by BOniani on 23/12/2026.
//

import SwiftUI
import XCTest
@testable import Spyfy

final class ContainerNamingTests: XCTestCase {
    @MainActor
    func testSharedSheetLayoutIsNamedByItsContent() {
        // A shared bottom sheet layout: the same header, then each sheet's own content.
        let sheet = AnyView(ScrollView { VStack { SheetHeader(); AnyView(PaymentView()) } }.padding())
        XCTAssertEqual(ScreenNamer.swiftUIName(of: UIHostingController(rootView: sheet)), "PaymentView")

        let noSlot = AnyView(VStack { SheetHeader(); Text("Plain") })
        XCTAssertNil(ScreenNamer.swiftUIName(of: UIHostingController(rootView: noSlot)), "the header isn't the screen")
    }

    @MainActor
    func testSharedContainerIsNamedByItsContent() {
        func name(_ view: some View) -> String? {
            ScreenNamer.swiftUIName(of: UIHostingController(rootView: AnyView(view.padding())))
        }
        XCTAssertEqual(name(SharedSheet(header: SheetHeader(), content: { PaymentView().padding() })), "PaymentView")
        let card: CardView? = CardView()
        XCTAssertEqual(name(SharedSheet(header: EmptyView(), content: { card })), "CardView")
        XCTAssertEqual(name(SharedSheet(header: SheetHeader(), content: { VStack { Text("Plain") } })), "SharedSheet",
                       "content without a name of its own")
        XCTAssertEqual(name(RowList(content: { _ in CardView() })), "RowList", "a row isn't the screen")
        XCTAssertEqual(ScreenNamer.swiftUIName(of: UIHostingController(
            rootView: SharedSheet(header: EmptyView(), content: { CardView() }))), "CardView")
    }

    @MainActor
    func testPartsOfAScreenDontNameIt() {
        // A plain stack holding the app's views isn't named after the first view in it.
        let stack = AnyView(VStack { PaymentView(); Text("Total") })
        XCTAssertNil(ScreenNamer.swiftUIName(of: UIHostingController(rootView: stack)))
    }

    @MainActor
    func testSplitViewIsNamedAfterTheScreenHoldingIt() {
        let page = UIHostingController(rootView: Text("Sidebar"))
        let stack = UINavigationController(rootViewController: page)
        let split = UISplitViewController()
        split.addChild(stack)
        let owner = UIHostingController(rootView: AnyView(AccountsView()))
        owner.addChild(split)
        XCTAssertEqual(ScreenNamer.stackOwnerName(of: page), "AccountsView")
    }

    @MainActor
    func testFirstScreenOfAStackIsNamedByWhatHoldsTheStack() {
        // `.fullScreenCover { NavigationStack { AccountsView() } }`: SwiftUI presents a hosting
        // controller holding a navigation controller, whose first screen hides AccountsView.
        let owner = UIHostingController(rootView: AnyView(AccountsView()))
        let screen = UIHostingController(rootView: AnyView(Text("hidden")))
        let stack = UINavigationController(rootViewController: screen)
        owner.addChild(stack)
        stack.didMove(toParent: owner)

        XCTAssertNil(ScreenNamer.swiftUIName(of: screen))
        XCTAssertEqual(ScreenNamer.stackOwnerName(of: screen), "AccountsView")
        XCTAssertFalse(ScreenDetector.isScreen(owner), "it holds a stack, not a screen")
        XCTAssertTrue(screen.lineage.contains { $0 === owner })

        let pushed = UIHostingController(rootView: AnyView(Text("next")))
        stack.pushViewController(pushed, animated: false)
        XCTAssertNil(ScreenNamer.stackOwnerName(of: pushed), "only the first screen takes the owner's name")
    }
}
