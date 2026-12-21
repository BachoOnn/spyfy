//
//  ScreenName.swift
//  Spyfy
//
//  Created by BOniani on 24/11/2026.
//

import Foundation

/// Turns runtime type names into readable screen names.
enum ScreenName {
    /// Shown for SwiftUI screens whose type is erased, such as `AnyView`.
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
        var unwrapped = true
        while unwrapped {
            unwrapped = false
            for wrapper in wrappers where name.hasPrefix(wrapper) && name.hasSuffix(">") {
                name = firstGenericArgument(String(name.dropFirst(wrapper.count).dropLast()))
                unwrapped = true
            }
        }
        name = stripModule(name)
        return name == "AnyView" || name.isEmpty ? unnamed : name
    }

    /// Keyboard and other private system controllers that are not real screens.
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

    /// `MyApp.ProfileView` becomes `ProfileView`. Generic arguments are kept as they are.
    static func stripModule(_ name: String) -> String {
        let base = name.prefix { $0 != "<" }
        let generics = name.dropFirst(base.count)
        let short = base.split(separator: ".").last.map(String.init) ?? String(base)
        return short + generics
    }
}
