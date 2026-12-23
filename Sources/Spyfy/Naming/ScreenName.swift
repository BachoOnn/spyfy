//
//  ScreenName.swift
//  Spyfy
//
//  Created by BOniani on 24/11/2026.
//

import Foundation

enum ScreenName {
    static let unnamed = "Unnamed SwiftUI screen"

    private static let wrappers = [
        "UIHostingController<",
        "PresentationHostingController<",
        "ModifiedContent<",
    ]

    private static let systemPrefixes = [
        "_", "UIInput", "UICompatibilityInput", "UISystemKeyboard",
        "UIEditingOverlay", "UIPrediction", "UIRemoteKeyboard", "UIKeyboard",
    ]

    /// `UIHostingController<ModifiedContent<MyApp.ProfileView, _PaddingLayout>>` becomes `ProfileView`.
    static func clean(_ typeName: String) -> String {
        var name = typeName.replacingOccurrences(of: "SwiftUI.", with: "")
        while let wrapper = wrappers.first(where: name.hasPrefix), name.hasSuffix(">") {
            name = firstGenericArgument(String(name.dropFirst(wrapper.count).dropLast()))
        }
        name = stripModule(name)
        return name == "AnyView" || name.isEmpty ? unnamed : name
    }

    static func isSystem(_ typeName: String) -> Bool {
        systemPrefixes.contains { typeName.hasPrefix($0) }
    }

    /// `ProfileView, _PaddingLayout` becomes `ProfileView`, ignoring commas inside `<>`.
    static func firstGenericArgument(_ arguments: String) -> String {
        var depth = 0
        for (index, character) in arguments.enumerated() {
            switch character {
            case "<": depth += 1
            case ">": depth -= 1
            case "," where depth == 0: return String(arguments.prefix(index))
            default: break
            }
        }
        return arguments
    }

    private static func stripModule(_ name: String) -> String {
        let base = name.prefix { $0 != "<" }
        let generics = name.dropFirst(base.count)
        let short = base.split(separator: ".").last.map(String.init) ?? String(base)
        return short + generics
    }
}
