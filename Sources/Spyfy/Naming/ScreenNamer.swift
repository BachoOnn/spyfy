//
//  ScreenNamer.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import SwiftUI
import UIKit

@MainActor
enum ScreenNamer {
    /// `nil` only for a skipped page that nothing names yet.
    static func name(of controller: UIViewController, isSkipped: Bool, tag: () -> String?) -> String? {
        let typeName = String(describing: type(of: controller))
        if ScreenDetector.isHosting(controller) {
            let name = (isSkipped ? nil : tag())
                ?? swiftUIName(of: controller)
                ?? stackOwnerName(of: controller)
                ?? ownHostName(typeName)
                ?? ScreenDetector.appleContent(of: controller).map(plainName)
            return name ?? (isSkipped ? nil : ScreenName.unnamed)
        }
        if let content = ScreenDetector.wrappedContent(of: controller) { return plainName(of: content) }
        return ScreenName.clean(typeName)
    }

    static func swiftUIName(of controller: UIViewController) -> String? {
        let name = ScreenName.appType(inController: String(reflecting: type(of: controller)))
        guard let root = ViewInspector.rootView(of: controller) else { return name }
        return ViewInspector.contentName(inside: root)
            ?? name
            ?? ViewInspector.viewName(inside: root)
            ?? ViewInspector.slotName(inside: root)
    }

    /// The first page of a SwiftUI `NavigationStack` hides its view, but the controller holding
    /// the stack still names it.
    static func stackOwnerName(of controller: UIViewController) -> String? {
        guard let stack = controller.parent as? UINavigationController,
              stack.viewControllers.first === controller,
              let owner = stack.lineage.dropFirst().first(where: { !($0 is UINavigationController || $0 is UISplitViewController) }),
              ScreenDetector.isHosting(owner)
        else { return nil }
        return swiftUIName(of: owner)
    }

    /// Generic hosts, such as a bottom sheet wrapper, say nothing about the screen.
    private static func ownHostName(_ typeName: String) -> String? {
        typeName.contains("<") || typeName.contains("HostingController") ? nil : ScreenName.clean(typeName)
    }

    private static func plainName(of controller: UIViewController) -> String {
        let typeName = String(describing: type(of: controller))
        guard ScreenDetector.isHosting(controller) else { return ScreenName.clean(typeName) }
        return swiftUIName(of: controller) ?? ownHostName(typeName) ?? ScreenName.unnamed
    }
}
