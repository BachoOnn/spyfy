//
//  TransitionClassifier.swift
//  Spyfy
//
//  Created by BOniani on 24/11/2026.
//

import UIKit

/// What Spyfy knows about a screen at the moment it appears.
struct AppearContext: Equatable {
    var isFirstScreen = false
    /// Never seen before. When nothing opened it, the app started over with it, for example by
    /// swapping its window's root after signing in.
    var isNew = false
    /// Set when the screen, or the navigation controller holding it, is being presented.
    var presentationStyle: UIModalPresentationStyle?
    var switchedTab = false
    /// Moving onto a navigation stack that already has a screen below it.
    var isPushed = false
}

/// Decides how a screen appeared or left. Pure functions, so they are easy to test.
enum TransitionClassifier {
    static func appearKind(_ context: AppearContext) -> ScreenEvent.Kind {
        if context.isFirstScreen { return .root }
        if let style = context.presentationStyle {
            return isFullScreen(style) ? .fullScreen : .sheet
        }
        if context.switchedTab { return .tab }
        if context.isPushed { return .push }
        return context.isNew ? .root : .reappear
    }

    /// Returns `nil` when the screen is only covered by another one, not leaving.
    static func disappearKind(isMovingFromParent: Bool, isBeingDismissed: Bool) -> ScreenEvent.Kind? {
        if isMovingFromParent { return .pop }
        if isBeingDismissed { return .dismiss }
        return nil
    }

    static func isFullScreen(_ style: UIModalPresentationStyle) -> Bool {
        style == .fullScreen || style == .overFullScreen
    }
}
