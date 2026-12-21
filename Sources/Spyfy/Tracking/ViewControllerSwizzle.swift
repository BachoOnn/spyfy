//
//  ViewControllerSwizzle.swift
//  Spyfy
//
//  Created by BOniani on 24/11/2026.
//

import UIKit

/// Swaps `viewDidAppear` and `viewDidDisappear` on every view controller so Spyfy sees them.
enum ViewControllerSwizzle {
    /// Runs once, the first time it is read. Swift makes static lets thread-safe.
    static let install: Void = {
        exchange(#selector(UIViewController.viewDidAppear(_:)), #selector(UIViewController.spyfy_viewDidAppear(_:)))
        exchange(#selector(UIViewController.viewDidDisappear(_:)), #selector(UIViewController.spyfy_viewDidDisappear(_:)))
    }()

    private static func exchange(_ original: Selector, _ replacement: Selector) {
        guard let originalMethod = class_getInstanceMethod(UIViewController.self, original),
              let replacementMethod = class_getInstanceMethod(UIViewController.self, replacement)
        else { return }
        method_exchangeImplementations(originalMethod, replacementMethod)
    }
}

extension UIViewController {
    @objc func spyfy_viewDidAppear(_ animated: Bool) {
        spyfy_viewDidAppear(animated) // Calls the original after the swap.
        ScreenTracker.shared.didAppear(self)
    }

    @objc func spyfy_viewDidDisappear(_ animated: Bool) {
        spyfy_viewDidDisappear(animated) // Calls the original after the swap.
        ScreenTracker.shared.didDisappear(self)
    }
}
