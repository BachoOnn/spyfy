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

    private static let frameworkModules: Set<String> = [
        "SwiftUI", "SwiftUICore", "Swift", "UIKit", "UIKitCore", "Foundation", "CoreGraphics", "Combine",
    ]

    /// The first type from the app itself inside a fully qualified type name, skipping SwiftUI's
    /// own wrappers: `SwiftUI.ModifiedContent<MyApp.ProfileView, SwiftUI._PaddingLayout>` gives
    /// `ProfileView`. `nil` when only framework types are inside.
    static func appType(in reflectedName: String) -> String? {
        // Types declared inside a function read `MyApp.(unknown context at $1a2b).Name`.
        let name = reflectedName.replacingOccurrences(
            of: #"\(unknown context at \$[0-9a-f]+\)\."#, with: "", options: .regularExpression
        )
        let tokens = name.split { "<>, ()[]:?".contains($0) }
        for token in tokens {
            let parts = token.split(separator: ".")
            guard parts.count > 1, !frameworkModules.contains(String(parts[0])) else { continue }
            let typeName = parts.dropFirst().joined(separator: ".")
            if typeName.hasPrefix("_") { continue }
            return typeName
        }
        return nil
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
