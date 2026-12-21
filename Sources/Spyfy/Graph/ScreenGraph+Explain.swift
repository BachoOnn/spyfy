//
//  ScreenGraph+Explain.swift
//  Spyfy
//
//  Created by BOniani on 21/12/2026.
//

import Foundation

extension ScreenGraph {
    /// One screen on the way from a tab's first screen to another screen.
    struct Step: Equatable {
        let name: String
        /// How the screen was first opened. `root` for a tab's first screen.
        let kind: ScreenEvent.Kind
    }

    /// The screens from the tab's first screen down to `name`, each with how it was opened.
    func path(to name: String) -> [Step] {
        guard node(name) != nil else { return [] }
        var steps: [Step] = []
        var screen = name
        var seen: Set<String> = []
        while seen.insert(screen).inserted {
            guard let opened = opener(of: screen) else {
                steps.append(Step(name: screen, kind: .root))
                break
            }
            steps.append(Step(name: screen, kind: opened.kind))
            screen = opened.screen
        }
        return steps.reversed()
    }

    /// How you got to a screen and how to leave it, in plain words.
    /// - Parameter tab: The name of the screen's tab, if the app has a tab bar.
    func explanation(of name: String, tab: String?) -> String {
        guard let node = node(name) else { return "" }
        let inside = tab.map { ", inside the \($0) tab" } ?? ""
        let times = node.visits == 1 ? "once" : "\(node.visits) times"

        guard let opened = opener(of: name) else {
            let isAppRoot = sections.first == name
            let start: String
            switch (isAppRoot, tab) {
            case (true, let tab?): start = "This is the first screen your app showed, in the \(tab) tab."
            case (true, nil): start = "This is the first screen your app showed."
            case (false, let tab?): start = "This is the first screen of the \(tab) tab. Tap \(tab) in the tab bar to get here."
            case (false, nil): start = "This screen was shown on its own, not opened from another screen."
            }
            return "\(start) It was opened \(times)."
        }

        let from = opened.screen
        let how: String
        switch opened.kind {
        case .sheet:
            how = "It slid up as a sheet over \(from)\(inside). Swipe it down or tap a close button to go back to \(from)."
        case .fullScreen:
            how = "It covered the whole screen, opened from \(from)\(inside). There is no swipe down: it needs a close button to go back to \(from)."
        default:
            how = "It was pushed from \(from)\(inside). The back button takes you back to \(from)."
        }
        return "\(how) It was opened \(times)."
    }

    /// Screens whose name contains `query`, ignoring case. Names that start with it come first.
    func search(_ query: String) -> [Node] {
        let query = query.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return [] }
        let hits = nodes.filter { $0.name.range(of: query, options: .caseInsensitive) != nil }
        let starts = hits.filter { $0.name.lowercased().hasPrefix(query.lowercased()) }
        return starts + hits.filter { !starts.contains($0) }
    }
}
