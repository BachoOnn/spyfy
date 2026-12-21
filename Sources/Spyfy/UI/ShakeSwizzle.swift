//
//  ShakeSwizzle.swift
//  Spyfy
//
//  Created by BOniani on 21/12/2026.
//

import UIKit

/// Opens the map when the device is shaken, by swapping `UIWindow.motionEnded` once.
/// A shake reaches the window unless a screen handles it itself without calling `super`.
enum ShakeSwizzle {
    /// Runs once, the first time it is read.
    static let install: Void = {
        let selector = #selector(UIResponder.motionEnded(_:with:))
        let replacementSelector = #selector(UIWindow.spyfy_motionEnded(_:with:))
        guard let original = class_getInstanceMethod(UIWindow.self, selector),
              let replacement = class_getInstanceMethod(UIWindow.self, replacementSelector)
        else { return }
        // UIWindow inherits motionEnded from UIResponder. Give UIWindow its own copy first,
        // so the swap changes windows only and not every responder.
        let added = class_addMethod(UIWindow.self, selector,
                                    method_getImplementation(replacement), method_getTypeEncoding(replacement))
        if added {
            class_replaceMethod(UIWindow.self, replacementSelector,
                                method_getImplementation(original), method_getTypeEncoding(original))
        } else {
            method_exchangeImplementations(original, replacement)
        }
    }()
}

extension UIWindow {
    @objc func spyfy_motionEnded(_ motion: UIEvent.EventSubtype, with event: UIEvent?) {
        spyfy_motionEnded(motion, with: event) // Calls the original after the swap.
        guard motion == .motionShake else { return }
        MainActor.assumeIsolated { Overlay.openMap() }
    }
}
