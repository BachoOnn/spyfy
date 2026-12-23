//
//  ScreenName+Label.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import Foundation

extension ScreenName {
    /// Short enough for the map: `ViewController` becomes `VC`.
    static func label(_ name: String) -> String {
        let suffix = "ViewController"
        guard name.hasSuffix(suffix), name != suffix else { return breakable(name) }
        return breakable(name.dropLast(suffix.count) + "VC")
    }

    /// Zero-width spaces let a long name wrap between its words.
    static func breakable(_ name: String) -> String {
        name.replacingOccurrences(of: #"(?<=[a-z0-9.])(?=[A-Z])"#, with: "\u{200B}", options: .regularExpression)
    }
}
