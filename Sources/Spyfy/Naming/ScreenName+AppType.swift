//
//  ScreenName+AppType.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import Foundation

extension ScreenName {
    private static let frameworkModules: Set<String> = [
        "SwiftUI", "SwiftUICore", "Swift", "UIKit", "UIKitCore", "Foundation", "CoreGraphics", "Combine",
    ]

    /// The app's own view that a SwiftUI type shows, or `nil` when the type alone can't tell.
    static func appType(in reflectedName: String) -> String? {
        screen(in: TypeNode(parsing: reflectedName))
    }

    /// An app's own generic hosting controller is named after its content.
    static func appType(inController reflectedName: String) -> String? {
        let root = TypeNode(parsing: reflectedName)
        if ownName(root.name) != nil { return root.arguments.first.flatMap(screen) }
        return screen(in: root)
    }

    /// `MyApp.Card<Swift.Int>` gives `Card`, `SwiftUI.ModifiedContent<MyApp.Card, …>` gives `nil`.
    static func ownType(in reflectedName: String) -> String? {
        ownName(TypeNode(parsing: reflectedName).name)
    }

    /// The view held by a container's property, either directly or as a `() -> View` closure.
    static func contentType(_ propertyType: String, in reflectedName: String) -> String? {
        let closure = "() -> "
        var node = TypeNode(parsing: propertyType.hasPrefix(closure) ? String(propertyType.dropFirst(closure.count)) : propertyType)
        guard TypeNode(parsing: reflectedName).arguments.contains(node) else { return nil }
        if node.name == "Swift.Optional", let shown = node.arguments.first { node = shown }
        return screen(in: node)
    }

    /// SwiftUI types that only wrap another view, such as `AnyView` and `ModifiedContent`.
    static func isWrapper(_ reflectedName: String) -> Bool {
        let outer = reflectedName.prefix { $0 != "<" }
        return outer.hasPrefix("SwiftUI.") && (outer.contains("AnyView") || outer.contains("Content"))
    }

    private static func screen(in node: TypeNode) -> String? {
        if let own = ownName(node.name) { return own }
        guard node.name.hasPrefix("SwiftUI.") else { return nil }
        let type = node.name.split(separator: ".").last.map(String.init) ?? node.name
        if type == "NavigationStack" || type.hasSuffix("LazyView") { return node.arguments.last.flatMap(screen) }
        if type.hasSuffix("PresentationModifier") || type == "_ConditionalContent" { return nil }
        let showsFirst = type == "ModifiedContent" || type == "Group"
            || ["HostingController", "AnyView", "Content"].contains(where: type.contains)
        return showsFirst ? node.arguments.first.flatMap(screen) : nil
    }

    /// `MyApp.Settings.ListView` gives `Settings.ListView`. Framework and private types give `nil`.
    private static func ownName(_ name: String) -> String? {
        guard !name.contains("("), !name.contains(" ") else { return nil }
        let parts = name.split(separator: ".")
        guard parts.count > 1, !frameworkModules.contains(String(parts[0])),
              let last = parts.last, !last.hasPrefix("_")
        else { return nil }
        return parts.dropFirst().joined(separator: ".")
    }
}
