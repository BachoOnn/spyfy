//
//  ScreenEvent.swift
//  Spyfy
//
//  Created by BOniani on 24/11/2026.
//

import Foundation

/// One thing that happened to a screen: it appeared, or it left.
public struct ScreenEvent: Identifiable, Hashable {
    /// How the screen appeared or left.
    public enum Kind: String, CaseIterable {
        /// The first screen the app showed, or a new start, such as after signing in.
        case root
        /// Pushed onto a navigation stack.
        case push
        /// Popped off a navigation stack.
        case pop
        /// Presented as a sheet (page sheet, form sheet and similar).
        case sheet
        /// Presented full screen.
        case fullScreen
        /// A presented screen was dismissed.
        case dismiss
        /// Shown by switching tabs.
        case tab
        /// Shown again because the screen above it went away.
        case reappear

        var symbol: String {
            switch self {
            case .root: "🏁"
            case .push: "➡️"
            case .pop: "⬅️"
            case .sheet: "⬆️"
            case .fullScreen: "⏫"
            case .dismiss: "⬇️"
            case .tab: "🔀"
            case .reappear: "↩️"
            }
        }
    }

    /// A unique id for this event.
    public let id = UUID()
    /// The screen's display name, such as `ProfileView`.
    public let screen: String
    /// How the screen appeared or left.
    public let kind: Kind
    /// When it happened.
    public let date = Date()
}
