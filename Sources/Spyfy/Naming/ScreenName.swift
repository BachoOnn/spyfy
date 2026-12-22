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

    /// A type name split into its parts: `SwiftUI.ModifiedContent<MyApp.Card, SwiftUI._PaddingLayout>`
    /// has the name `SwiftUI.ModifiedContent` and two arguments.
    struct TypeNode: Equatable {
        let name: String
        let arguments: [TypeNode]
    }

    /// The app's own view a fully qualified SwiftUI type shows, looking only where the screen
    /// itself sits: the content of `ModifiedContent`, the root of a `NavigationStack`, the
    /// view inside `AnyView` storage or a hosting controller. Views inside stacks, modifiers,
    /// environment objects and presented sheets are never used. `nil` when it can't tell.
    static func appType(in reflectedName: String) -> String? {
        screen(in: parse(reflectedName))
    }

    /// Like `appType(in:)`, for a hosting controller's type. An app's own generic hosting
    /// controller, such as `MyApp.SheetHost<MyApp.Card>`, is named after its content.
    static func appType(inController reflectedName: String) -> String? {
        let root = parse(reflectedName)
        if ownName(root.name) != nil { return root.arguments.first.flatMap(screen) }
        return screen(in: root)
    }

    /// The outer type of a type name, if the app declared it: `MyApp.Card<Swift.Int>` gives
    /// `Card`, `SwiftUI.ModifiedContent<MyApp.Card, …>` gives nil.
    static func ownType(in reflectedName: String) -> String? {
        ownName(parse(reflectedName).name)
    }

    static func parse(_ reflectedName: String) -> TypeNode {
        // Types declared inside a function read `MyApp.(unknown context at $1a2b).Name`.
        let text = Array(reflectedName.replacingOccurrences(
            of: #"\(unknown context at \$[0-9a-f]+\)\."#, with: "", options: .regularExpression
        ))
        var index = 0
        return node(in: text, at: &index)
    }

    private static func node(in text: [Character], at index: inout Int) -> TypeNode {
        var name = ""
        var arguments: [TypeNode] = []
        var parentheses = 0
        while index < text.count {
            let character = text[index]
            if parentheses == 0 {
                if character == "<" {
                    index += 1
                    arguments.append(node(in: text, at: &index))
                    while index < text.count, text[index] == "," {
                        index += 1
                        arguments.append(node(in: text, at: &index))
                    }
                    index += 1 // The closing ">".
                    continue
                }
                let isArrow = character == ">" && name.last == "-"
                if character == ",", !isArrow { break }
                if character == ">", !isArrow { break }
            }
            if character == "(" { parentheses += 1 }
            if character == ")" { parentheses -= 1 }
            name.append(character)
            index += 1
        }
        return TypeNode(name: name.trimmingCharacters(in: .whitespaces), arguments: arguments)
    }

    private static func screen(in node: TypeNode) -> String? {
        if let own = ownName(node.name) { return own }
        guard node.name.hasPrefix("SwiftUI.") else { return nil }
        let type = node.name.split(separator: ".").last.map(String.init) ?? node.name
        // The page of a `navigationDestination` and lazily built roots: the view comes last.
        if type == "NavigationStack" || type.hasSuffix("LazyView") { return node.arguments.last.flatMap(screen) }
        if type.hasSuffix("PresentationModifier") { return nil }
        // An `if`/`else`: the name alone can't tell which branch is showing.
        if type == "_ConditionalContent" { return nil }
        if type == "ModifiedContent" || type == "Group" || type.contains("HostingController")
            || type.contains("AnyView") || type.contains("Content") {
            return node.arguments.first.flatMap(screen)
        }
        return nil
    }

    /// `MyApp.Settings.ListView` gives `Settings.ListView`; framework and private types give nil.
    private static func ownName(_ name: String) -> String? {
        // Tuples and function types, such as `(A, B)`, aren't types of the app.
        guard !name.contains("("), !name.contains(" ") else { return nil }
        let parts = name.split(separator: ".")
        guard parts.count > 1, !frameworkModules.contains(String(parts[0])),
              let last = parts.last, !last.hasPrefix("_")
        else { return nil }
        return parts.dropFirst().joined(separator: ".")
    }

    /// What a generic view of the app shows, for a property of it that holds its content:
    /// `MyApp.Sheet<MyApp.Filters>` keeps a `MyApp.Filters` or a `() -> MyApp.Filters`.
    static func contentType(_ propertyType: String, in reflectedName: String) -> String? {
        var node = parse(propertyType.hasPrefix("() -> ") ? String(propertyType.dropFirst(6)) : propertyType)
        guard parse(reflectedName).arguments.contains(node) else { return nil }
        // The content is an `if` without `else`: it is on screen, so the view is there.
        if node.name == "Swift.Optional", let shown = node.arguments.first { node = shown }
        return screen(in: node)
    }

    /// A name that fits on the map: `ViewController` becomes `VC`, and it can wrap between words.
    static func label(_ name: String) -> String {
        let suffix = "ViewController"
        guard name.hasSuffix(suffix), name != suffix else { return breakable(name) }
        return breakable(name.dropLast(suffix.count) + "VC")
    }

    /// Adds invisible break points, so `ProfileDetailsView` wraps between its words instead of
    /// in the middle of one.
    static func breakable(_ name: String) -> String {
        name.replacingOccurrences(of: #"(?<=[a-z0-9.])(?=[A-Z])"#, with: "\u{200B}", options: .regularExpression)
    }

    /// SwiftUI types that only wrap another view, such as `AnyView` and `ModifiedContent`.
    static func isWrapper(_ reflectedName: String) -> Bool {
        let outer = reflectedName.prefix { $0 != "<" }
        return outer.hasPrefix("SwiftUI.") && (outer.contains("AnyView") || outer.contains("Content"))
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
