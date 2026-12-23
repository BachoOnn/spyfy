//
//  AppTypeTests.swift
//  SpyfyTests
//
//  Created by BOniani on 23/12/2026.
//

import XCTest
@testable import Spyfy

final class AppTypeTests: XCTestCase {
    func testAppTypeSkipsSwiftUIWrappers() {
        XCTAssertEqual(ScreenName.appType(in: "SwiftUI.ModifiedContent<MyApp.ProfileView, SwiftUI._PaddingLayout>"), "ProfileView")
        XCTAssertEqual(ScreenName.appType(in: "SwiftUI.UIHostingController<MyApp.Settings.ListView>"), "Settings.ListView")
        XCTAssertEqual(ScreenName.appType(in: "SwiftUI.AnyViewStorage<SwiftUI._ViewModifier_Content<MyApp.Sheet>>"), "Sheet")
        XCTAssertEqual(ScreenName.appType(in: "MyApp.(unknown context at $10a4c).LocalView"), "LocalView")
        XCTAssertNil(ScreenName.appType(in: "SwiftUI.UIHostingController<SwiftUI.AnyView>"))
        XCTAssertNil(ScreenName.appType(in: "Swift.Optional<SwiftUI.Text>"))
    }

    func testOnlyTheScreensOwnPlaceGivesTheName() {
        XCTAssertEqual(ScreenName.appType(in: "MyApp.(unknown context at $1f).Card<Swift.Int>"), "Card")
        XCTAssertNil(ScreenName.appType(in: "Swift.Optional<MyApp.Store>"))
        XCTAssertNil(ScreenName.ownType(in: "(MyApp.Header, SwiftUI.AnyView)"), "a tuple isn't a type of the app")
        // Environment objects and modifiers belong to the screen, they aren't it.
        let env = "SwiftUI._EnvironmentKeyWritingModifier<Swift.Optional<MyApp.Navigator>>"
        XCTAssertNil(ScreenName.appType(in: "SwiftUI.ModifiedContent<SwiftUI.AnyView, \(env)>"))
        XCTAssertEqual(ScreenName.appType(in: "SwiftUI.ModifiedContent<MyApp.Pay, \(env)>"), "Pay")
        // Nor is the first view inside a stack.
        XCTAssertNil(ScreenName.appType(in: "SwiftUI.VStack<SwiftUI.TupleView<(MyApp.Row, SwiftUI.Text)>>"))
        XCTAssertEqual(ScreenName.appType(in: "SwiftUI.NavigationStack<SwiftUI.NavigationPath, MyApp.Accounts>"), "Accounts")
    }

    func testPushedPagesAndLazyRootsAreNamed() {
        let page = "SwiftUI.ModifiedContent<SwiftUI.ParameterizedLazyView<Swift.String, MyApp.Article>, SwiftUI.ReadDestinationsModifier>"
        XCTAssertEqual(ScreenName.appType(in: "SwiftUI.AnyViewStorage<\(page)>"), "Article")
        XCTAssertEqual(ScreenName.appType(in: "SwiftUI.UIHostingController<SwiftUI.LazyView<MyApp.Root>>"), "Root")
        XCTAssertEqual(ScreenName.appType(in: "SwiftUI.Group<MyApp.Root>"), "Root")
    }

    func testIfElseIsLeftToTheLiveView() {
        XCTAssertNil(ScreenName.appType(in: "SwiftUI._ConditionalContent<MyApp.Home, MyApp.Login>"))
    }

    func testTypeNamesWithFunctionsAndTuplesParse() {
        let node = TypeNode(parsing: "SwiftUI.ModifiedContent<MyApp.Pay, MyApp.Tap<(Swift.Int, Swift.Int) -> Swift.Bool>>")
        XCTAssertEqual(node.arguments.count, 2)
        XCTAssertEqual(node.arguments[1].arguments.first?.name, "(Swift.Int, Swift.Int) -> Swift.Bool")
    }

    func testAppsOwnHostingControllerIsNamedAfterItsContent() {
        let wrapper = "Common.SheetHost<SwiftUI.ModifiedContent<MyApp.Transfer, SwiftUI._EnvironmentKeyWritingModifier<Swift.Optional<Common.Handler>>>>"
        XCTAssertEqual(ScreenName.appType(inController: wrapper), "Transfer")
        XCTAssertNil(ScreenName.appType(inController: "Common.SheetHost<SwiftUI.AnyView>"))
    }

    func testPresentedViewDoesNotNameTheScreenBelow() {
        let sheet = "SwiftUI.(unknown context at $1ca6).SheetPresentationModifier<SwiftUI.Item, MyApp.Sheet, SwiftUI.Anchor>"
        XCTAssertNil(ScreenName.appType(in: "SwiftUI.ModifiedContent<SwiftUI.Text, \(sheet)>"))
        XCTAssertEqual(ScreenName.appType(in: "SwiftUI.ModifiedContent<MyApp.Home, \(sheet)>"), "Home")
    }
}
