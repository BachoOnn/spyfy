//
//  ViewInspector.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import SwiftUI
import UIKit

/// Looks inside SwiftUI values for the app's own view.
@MainActor
enum ViewInspector {
    static func rootView(of controller: UIViewController) -> Any? {
        if let host = controller as? UIHostingController<AnyView> { return host.rootView }
        var mirrors = [Mirror(reflecting: controller)]
        for _ in 0..<8 {
            var next: [Mirror] = []
            for mirror in mirrors {
                for child in mirror.children {
                    if child.label == "rootView" || child.label == "_rootView" { return child.value }
                    if child.label == "host" || child.label == "_host" { next.append(Mirror(reflecting: child.value)) }
                }
                if let parent = mirror.superclassMirror { next.append(parent) }
            }
            mirrors = next
        }
        return nil
    }

    /// Unwraps `AnyView` and modifiers. Stacks and lists stay closed: a view in there is only a
    /// part of the screen.
    static func viewName(inside value: Any, depth: Int = 0) -> String? {
        let typeName = String(reflecting: type(of: value))
        if let name = ScreenName.appType(in: typeName) { return name }
        guard depth < 16, ScreenName.isWrapper(typeName) else { return nil }
        return firstName(in: value) { viewName(inside: $0, depth: depth + 1) }
    }

    /// The view in the `content` property of a shared container, such as `BottomSheet<FiltersView>`.
    static func contentName(inside value: Any, depth: Int = 0) -> String? {
        let typeName = String(reflecting: type(of: value))
        if ScreenName.ownType(in: typeName) != nil {
            guard typeName.contains("<"),
                  let content = Mirror(reflecting: value).children.first(where: { $0.label == "content" })
            else { return nil }
            return ScreenName.contentType(String(reflecting: type(of: content.value)), in: typeName)
        }
        guard depth < 16, ScreenName.isWrapper(typeName) else { return nil }
        return firstName(in: value) { contentName(inside: $0, depth: depth + 1) }
    }

    /// The app's view behind an inner `AnyView`, where shared layouts put their real content.
    static func slotName(inside value: Any, inSlot: Bool = false, depth: Int = 0) -> String? {
        let typeName = String(reflecting: type(of: value))
        if let own = ScreenName.ownType(in: typeName) { return inSlot ? own : nil }
        guard depth < 40, value is any View || isViewStorage(typeName) else { return nil }
        // The outermost AnyView wraps the whole screen, so it isn't a slot.
        let slot = inSlot || (typeName == "SwiftUI.AnyView" && depth > 0)
        return firstName(in: value) { slotName(inside: $0, inSlot: slot, depth: depth + 1) }
    }

    private static func isViewStorage(_ typeName: String) -> Bool {
        typeName.hasPrefix("(") || typeName.hasPrefix("Swift.Optional<")
            || typeName.contains("AnyViewStorage<") || typeName.contains("_ConditionalContent<")
    }

    private static func firstName(in value: Any, _ find: (Any) -> String?) -> String? {
        for child in Mirror(reflecting: value).children where child.label != "modifier" {
            if let name = find(child.value) { return name }
        }
        return nil
    }
}
