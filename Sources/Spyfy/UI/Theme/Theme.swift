//
//  Theme.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import SwiftUI

enum Theme {
    static let bundle = Bundle.module

    static let background = RadialGradient(
        colors: [Color(.backgroundTop), Color(.background)],
        center: .top, startRadius: 0, endRadius: 520
    )

    private static let tabColors: [ColorResource] = [.tabBlue, .tabGreen, .tabOrange, .tabPink, .tabPurple]

    static func tabColor(_ index: Int) -> Color {
        Color(tabColors[index % tabColors.count])
    }
}
