//
//  ColorTests.swift
//  SpyfyTests
//
//  Created by BOniani on 23/12/2026.
//

import SwiftUI
import XCTest
@testable import Spyfy

final class ColorTests: XCTestCase {
    func testEveryColorIsInTheAssets() {
        let names = [
            "Background", "BackgroundTop", "Card", "CardRaised", "Bar", "Badge", "Field", "Scrim",
            "TextPrimary", "TextTitle", "TextBody", "TextSecondary", "TextTertiary", "TextOnLight", "TextOnLightSecondary",
            "Accent", "AccentBorder", "FieldBorder", "Icon", "IconVisited", "IconDisabled",
            "KindPush", "KindSheet", "KindFullScreen", "ChipPush", "ChipSheet", "ChipFullScreen", "Leak",
            "TabBlue", "TabGreen", "TabOrange", "TabPink", "TabPurple",
        ]
        for name in names {
            XCTAssertNotNil(UIColor(named: name, in: Theme.bundle, compatibleWith: nil), name)
        }
    }

    func testTabColorsStartOverAfterTheLastOne() {
        XCTAssertEqual(Theme.tabColor(0), Theme.tabColor(5))
        XCTAssertNotEqual(Theme.tabColor(0), Theme.tabColor(1))
    }
}
