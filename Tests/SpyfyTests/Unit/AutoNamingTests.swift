//
//  AutoNamingTests.swift
//  SpyfyTests
//
//  Created by BOniani on 21/12/2026.
//

import SwiftUI
import XCTest
@testable import Spyfy

private struct PaymentView: View {
    var body: some View { Text("Pay") }
}

private final class CardViewController: UIViewController {}
private final class SheetWrapper: UIViewController {}

final class AutoNamingTests: XCTestCase {
    func testAppTypeSkipsSwiftUIWrappers() {
        XCTAssertEqual(ScreenName.appType(in: "SwiftUI.ModifiedContent<MyApp.ProfileView, SwiftUI._PaddingLayout>"), "ProfileView")
        XCTAssertEqual(ScreenName.appType(in: "SwiftUI.UIHostingController<MyApp.Settings.ListView>"), "Settings.ListView")
        XCTAssertEqual(ScreenName.appType(in: "SwiftUI.AnyViewStorage<SwiftUI._ViewModifier_Content<MyApp.Sheet>>"), "Sheet")
        XCTAssertEqual(ScreenName.appType(in: "MyApp.(unknown context at $10a4c).LocalView"), "LocalView")
        XCTAssertNil(ScreenName.appType(in: "SwiftUI.UIHostingController<SwiftUI.AnyView>"))
        XCTAssertNil(ScreenName.appType(in: "Swift.Optional<SwiftUI.Text>"))
    }

    @MainActor
    func testHostingControllerIsNamedAfterItsView() {
        XCTAssertEqual(ScreenTracker.swiftUIName(of: UIHostingController(rootView: PaymentView())), "PaymentView")
        XCTAssertEqual(ScreenTracker.swiftUIName(of: UIHostingController(rootView: PaymentView().padding())), "PaymentView")
    }

    @MainActor
    func testViewHiddenInAnyViewIsFound() {
        // SwiftUI shows sheets and pushed pages in hosting controllers of AnyView.
        let host = UIHostingController(rootView: AnyView(PaymentView().padding()))
        XCTAssertEqual(ScreenTracker.swiftUIName(of: host), "PaymentView")
        XCTAssertNil(ScreenTracker.swiftUIName(of: UIHostingController(rootView: AnyView(Text("Hi")))))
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
        XCTAssertNil(ScreenTracker.wrappedContent(of: wrapper), "not presented yet")

        base.present(wrapper, animated: false)
        XCTAssertTrue(ScreenTracker.wrappedContent(of: wrapper) === card)

        // A wrapper holding more than one child is a screen of its own.
        wrapper.addChild(UIViewController())
        XCTAssertNil(ScreenTracker.wrappedContent(of: wrapper))
        base.dismiss(animated: false)
    }
}
