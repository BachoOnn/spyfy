//
//  SpyfyWindow.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import UIKit

/// A window Spyfy draws in. Screens inside it are never tracked.
final class SpyfyWindow: UIWindow {
    /// Touches outside go to the app below. `nil` takes them all.
    var touchArea: (() -> CGRect)?

    /// Touching the button must not take the keyboard, or VoiceOver, away from the app.
    override var canBecomeKey: Bool { touchArea == nil }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        if let touchArea, !touchArea().contains(point) { return nil }
        return super.hitTest(point, with: event)
    }
}
