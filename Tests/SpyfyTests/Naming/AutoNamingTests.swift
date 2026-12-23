//
//  AutoNamingTests.swift
//  SpyfyTests
//
//  Created by BOniani on 21/12/2026.
//

import SwiftUI
import XCTest
@testable import Spyfy

final class AutoNamingTests: XCTestCase {
    @MainActor
    func testViewInsideSeveralAnyViewsIsFound() {
        // Apps often wrap a sheet's content in their own AnyView, inside SwiftUI's.
        let nested = AnyView(AnyView(PaymentView()).environment(\.locale, Locale(identifier: "en")).padding())
        XCTAssertEqual(ScreenNamer.swiftUIName(of: UIHostingController(rootView: AnyView(nested))), "PaymentView")
    }

    @MainActor
    func testViewBehindAnIfIsFound() {
        // SwiftUI's sheets hold their content behind an `if`, as `_ConditionalContent`.
        @ViewBuilder func content(_ shown: Bool) -> some View {
            if shown { AnyView(AnyView(PaymentView()).padding()) } else { AnyView(Text("None")) }
        }
        let host = UIHostingController(rootView: AnyView(content(true).environment(\.locale, Locale(identifier: "en"))))
        XCTAssertEqual(ScreenNamer.swiftUIName(of: host), "PaymentView")
    }

    @MainActor
    func testShownBranchOfAnIfNamesTheScreen() {
        @ViewBuilder func content(_ loggedIn: Bool) -> some View {
            if loggedIn { CardView() } else { PaymentView() }
        }
        XCTAssertEqual(ScreenNamer.swiftUIName(of: UIHostingController(rootView: content(false))), "PaymentView")
        XCTAssertEqual(ScreenNamer.swiftUIName(of: UIHostingController(rootView: content(true))), "CardView")
    }

    @MainActor
    func testHostingControllerIsNamedAfterItsView() {
        XCTAssertEqual(ScreenNamer.swiftUIName(of: UIHostingController(rootView: PaymentView())), "PaymentView")
        XCTAssertEqual(ScreenNamer.swiftUIName(of: UIHostingController(rootView: PaymentView().padding())), "PaymentView")
    }

    @MainActor
    func testViewHiddenInAnyViewIsFound() {
        // SwiftUI shows sheets and pushed pages in hosting controllers of AnyView.
        let host = UIHostingController(rootView: AnyView(PaymentView().padding()))
        XCTAssertEqual(ScreenNamer.swiftUIName(of: host), "PaymentView")
        XCTAssertNil(ScreenNamer.swiftUIName(of: UIHostingController(rootView: AnyView(Text("Hi")))))
    }
}
