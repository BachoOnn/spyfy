//
//  TransitionClassifierTests.swift
//  SpyfyTests
//
//  Created by BOniani on 24/11/2026.
//

import UIKit
import XCTest
@testable import Spyfy

final class TransitionClassifierTests: XCTestCase {
    func testFirstScreenIsRoot() {
        XCTAssertEqual(TransitionClassifier.appearKind(.init(isFirstScreen: true, isPushed: true)), .root)
    }

    func testPageSheetIsSheet() {
        XCTAssertEqual(TransitionClassifier.appearKind(.init(presentationStyle: .pageSheet)), .sheet)
        XCTAssertEqual(TransitionClassifier.appearKind(.init(presentationStyle: .formSheet)), .sheet)
        XCTAssertEqual(TransitionClassifier.appearKind(.init(presentationStyle: .automatic)), .sheet)
    }

    func testFullScreenIsFullScreen() {
        XCTAssertEqual(TransitionClassifier.appearKind(.init(presentationStyle: .fullScreen)), .fullScreen)
        XCTAssertEqual(TransitionClassifier.appearKind(.init(presentationStyle: .overFullScreen)), .fullScreen)
    }

    func testPresentationWinsOverPush() {
        XCTAssertEqual(TransitionClassifier.appearKind(.init(presentationStyle: .pageSheet, isPushed: true)), .sheet)
    }

    func testTabSwitchWinsOverPush() {
        XCTAssertEqual(TransitionClassifier.appearKind(.init(switchedTab: true, isPushed: true)), .tab)
    }

    func testPush() {
        XCTAssertEqual(TransitionClassifier.appearKind(.init(isPushed: true)), .push)
    }

    func testNewScreenThatNothingOpenedIsANewStart() {
        XCTAssertEqual(TransitionClassifier.appearKind(.init(isNew: true)), .root)
        XCTAssertEqual(TransitionClassifier.appearKind(.init(isNew: true, isPushed: true)), .push)
        XCTAssertEqual(TransitionClassifier.appearKind(.init(isNew: true, switchedTab: true)), .tab)
    }

    func testNothingSpecialIsReappear() {
        XCTAssertEqual(TransitionClassifier.appearKind(.init()), .reappear)
    }

    func testDisappearKinds() {
        XCTAssertEqual(TransitionClassifier.disappearKind(isMovingFromParent: true, isBeingDismissed: false), .pop)
        XCTAssertEqual(TransitionClassifier.disappearKind(isMovingFromParent: false, isBeingDismissed: true), .dismiss)
        XCTAssertNil(TransitionClassifier.disappearKind(isMovingFromParent: false, isBeingDismissed: false))
    }
}
