//
//  ScreenGraph+Leaks.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import Foundation

extension ScreenGraph {
    static func leakExplanation(of name: String, copies: Int) -> String {
        let what = copies == 1
            ? "You left \(name), but it is still in memory. Something is holding on to it."
            : "You left \(name), but \(copies) copies of it are still in memory. Something is holding on to them."
        return what + " That is a memory leak, unless your app keeps this screen on purpose to show it again."
    }

    /// Most common reasons first.
    static let leakChecks: [(title: String, text: String)] = [
        ("Closures", "A closure that uses self, stored by the screen or by something it owns, such as a table's data source. Write [weak self] in it."),
        ("Delegates", "A delegate property that points back to the screen. Declare it as weak var."),
        ("Timers", "A repeating timer that is still running. Call invalidate() when the screen leaves."),
        ("Tasks and observers", "A Task that never ends, or a notification observer. Cancel or remove it when the screen leaves."),
    ]
}
