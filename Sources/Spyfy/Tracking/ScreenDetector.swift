//
//  ScreenDetector.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import SwiftUI
import UIKit

/// Tells real screens apart from containers, alerts and system controllers.
@MainActor
enum ScreenDetector {
    static func isScreen(_ controller: UIViewController) -> Bool {
        if isContainer(controller) || controller is UIAlertController || isUIKitInternal(controller) { return false }
        if ScreenName.isSystem(String(describing: type(of: controller))) { return false }
        if wrapsContainer(controller) || isPartOfScreen(controller) { return false }
        if let window = controller.viewIfLoaded?.window, isSystemWindow(type(of: window)) { return false }
        guard let parent = controller.parent else { return isRootOrPresented(controller) }
        return parent is UINavigationController || parent is UITabBarController
    }

    static func isSpyfy(_ controller: UIViewController) -> Bool {
        controller.viewIfLoaded?.window is SpyfyWindow
            || controller.presentingViewController?.viewIfLoaded?.window is SpyfyWindow
    }

    static func isContainer(_ controller: UIViewController) -> Bool {
        controller is UINavigationController || controller is UITabBarController
            || controller is UISplitViewController
    }

    static func isHosting(_ controller: UIViewController) -> Bool {
        sequence(first: type(of: controller) as AnyClass, next: { class_getSuperclass($0) })
            .contains { NSStringFromClass($0).contains("HostingController") }
    }

    /// The screen inside a presented wrapper, such as the ones bottom sheet libraries use.
    static func wrappedContent(of controller: UIViewController) -> UIViewController? {
        guard controller.presentingViewController != nil,
              controller.children.count == 1, let child = controller.children.first, !isContainer(child),
              !(controller is UIPageViewController || child is UIPageViewController)
        else { return nil }
        return child
    }

    /// Apple's own controller shown by a SwiftUI cover, such as `.quickLookPreview`.
    static func appleContent(of controller: UIViewController) -> UIViewController? {
        guard let content = wrappedContent(of: controller) else { return nil }
        return isFromAppleFramework(type(of: content)) || isUIKitInternal(content) ? content : nil
    }

    /// A plain `UIViewController` doesn't count: apps use it as a screen.
    static func isUIKitInternal(_ controller: UIViewController) -> Bool {
        let type = type(of: controller)
        return type != UIViewController.self && Bundle(for: type) == Bundle(for: UIViewController.self)
    }

    /// Frameworks other than UIKit and SwiftUI, whose controllers hold the app's own screens.
    static func isFromAppleFramework(_ type: AnyClass) -> Bool {
        let bundle = Bundle(for: type)
        return bundle != Bundle(for: UIViewController.self)
            && bundle != Bundle(for: UIHostingController<EmptyView>.self)
            && bundle.bundlePath.contains("/System/Library/")
    }

    static func isSystemWindow(_ type: UIWindow.Type) -> Bool {
        type != UIWindow.self && Bundle(for: type) == Bundle(for: UIWindow.self)
    }

    /// SwiftUI puts its TabView and NavigationStack in hosting controllers of their own.
    private static func wrapsContainer(_ controller: UIViewController) -> Bool {
        controller.children.contains(where: isContainer)
            && !(controller.parent is UINavigationController)
            && !isFromAppleFramework(type(of: controller))
    }

    private static func isPartOfScreen(_ controller: UIViewController) -> Bool {
        controller.lineage.dropFirst().contains {
            (!isContainer($0) && $0.parent is UINavigationController) || isFromAppleFramework(type(of: $0))
        }
    }

    /// False for a view added to the window by hand, such as a floating debug button.
    private static func isRootOrPresented(_ controller: UIViewController) -> Bool {
        guard let window = controller.viewIfLoaded?.window else { return true }
        return window.rootViewController === controller || controller.presentingViewController != nil
    }
}
