//
//  ScreenNameTests.swift
//  SpyfyTests
//
//  Created by BOniani on 24/11/2026.
//

import XCTest
@testable import Spyfy

final class ScreenNameTests: XCTestCase {
    func testUIKitControllerKeepsItsName() {
        XCTAssertEqual(ScreenName.clean("LoginViewController"), "LoginViewController")
    }

    func testModulePrefixIsRemoved() {
        XCTAssertEqual(ScreenName.clean("MyApp.LoginViewController"), "LoginViewController")
    }

    func testHostingControllerIsUnwrapped() {
        XCTAssertEqual(ScreenName.clean("UIHostingController<ProfileView>"), "ProfileView")
    }

    func testModifiedContentIsUnwrapped() {
        let typeName = "UIHostingController<ModifiedContent<MyApp.ProfileView, _EnvironmentKeyWritingModifier<Optional<Store>>>>"
        XCTAssertEqual(ScreenName.clean(typeName), "ProfileView")
    }

    func testSwiftUIModulePrefixIsIgnored() {
        XCTAssertEqual(ScreenName.clean("SwiftUI.UIHostingController<SettingsView>"), "SettingsView")
    }

    func testAnyViewBecomesUnnamed() {
        XCTAssertEqual(ScreenName.clean("UIHostingController<AnyView>"), ScreenName.unnamed)
        XCTAssertEqual(ScreenName.clean("PresentationHostingController<AnyView>"), ScreenName.unnamed)
    }

    func testGenericScreenKeepsItsArguments() {
        XCTAssertEqual(ScreenName.clean("MyApp.ListView<MyApp.Movie>"), "ListView<MyApp.Movie>")
    }

    func testFirstGenericArgumentIgnoresNestedCommas() {
        XCTAssertEqual(ScreenName.firstGenericArgument("A<B, C>, D"), "A<B, C>")
    }

    func testKeyboardControllersAreSystem() {
        XCTAssertTrue(ScreenName.isSystem("UIInputWindowController"))
        XCTAssertTrue(ScreenName.isSystem("_UIRemoteInputViewController"))
        XCTAssertFalse(ScreenName.isSystem("ProfileViewController"))
    }

    func testMapLabelIsShortAndWrapsBetweenWords() {
        XCTAssertEqual(ScreenName.label("ProfileDetailsViewController"), "Profile\u{200B}Details\u{200B}VC")
        XCTAssertEqual(ScreenName.label("ViewController"), "View\u{200B}Controller")
        XCTAssertEqual(ScreenName.label("OTPView"), "OTPView")
        XCTAssertEqual(ScreenName.label("Settings.ListView"), "Settings.\u{200B}List\u{200B}View")
    }
}
