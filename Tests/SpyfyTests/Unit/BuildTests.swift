//
//  BuildTests.swift
//  SpyfyTests
//
//  Created by BOniani on 22/12/2026.
//

import XCTest
@testable import Spyfy

final class BuildTests: XCTestCase {
    func testOnlyAppStoreInstallsAreBlocked() {
        XCTAssertTrue(Spyfy.isFromAppStore(hasProfile: false, receiptName: "receipt"))
        XCTAssertFalse(Spyfy.isFromAppStore(hasProfile: false, receiptName: "sandboxReceipt"), "TestFlight")
        XCTAssertFalse(Spyfy.isFromAppStore(hasProfile: true, receiptName: "receipt"), "Xcode, ad hoc or enterprise")
        XCTAssertFalse(Spyfy.isFromAppStore(hasProfile: false, receiptName: nil))
    }
}
