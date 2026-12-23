//
//  ConsoleLog.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import Foundation

enum ConsoleLog {
    static func event(_ event: ScreenEvent) {
        let kind = event.kind.rawValue.padding(toLength: 10, withPad: " ", startingAt: 0)
        print("🕵️ Spyfy  \(event.kind.symbol) \(kind) \(event.screen)")
    }

    static func leak(of screen: String, isLeaking: Bool) {
        print(isLeaking
            ? "🕵️ Spyfy  🔴 leak       \(screen) left the screen but is still in memory. Tap it on the map for what to check."
            : "🕵️ Spyfy  🟢 leak over  \(screen) was released or shown again.")
    }

    static func namingHint() {
        print("🕵️ Spyfy  💡 Add .spyfy(\"Name\") to the root view of a SwiftUI screen to name it.")
    }
}
