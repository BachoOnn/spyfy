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
        let others = otherOpeners(of: name)
        let also = others.isEmpty ? "" : " It was also opened from \(others.formatted(.list(type: .and).locale(Locale(identifier: "en"))))."
        return "\(how) It was opened \(times).\(also)"
    }

    /// The other screens that opened this one, after the first.
    private func otherOpeners(of name: String) -> [String] {
        var seen: Set<String> = [opener(of: name)?.screen ?? name]
        return edges.filter { $0.to == name && seen.insert($0.from).inserted }.map(\.from)
    }

    /// What it means that a screen is still in memory after it left, and what to check.
    /// - Parameter copies: How many copies of the screen are still in memory.
    static func leakExplanation(of name: String, copies: Int) -> String {
        let what = copies == 1
            ? "You left \(name), but it is still in memory. Something is holding on to it."
            : "You left \(name), but \(copies) copies of it are still in memory. Something is holding on to them."
        return what + " That is a memory leak, unless your app keeps this screen on purpose to show it again."
    }

    /// The usual reasons a screen is never released, most common first.
    static let leakChecks: [(title: String, text: String)] = [
        ("Closures", "A closure that uses self, stored by the screen or by something it owns, such as a table's data source. Write [weak self] in it."),
        ("Delegates", "A delegate property that points back to the screen. Declare it as weak var."),
        ("Timers", "A repeating timer that is still running. Call invalidate() when the screen leaves."),
        ("Tasks and observers", "A Task that never ends, or a notification observer. Cancel or remove it when the screen leaves."),
    ]

    /// Screens whose name contains `query`, ignoring case. Names that start with it come first.
    func search(_ query: String) -> [Node] {
        let query = query.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return [] }
        let hits = nodes.filter { $0.name.range(of: query, options: .caseInsensitive) != nil }
        let starts = hits.filter { $0.name.lowercased().hasPrefix(query.lowercased()) }
        return starts + hits.filter { !starts.contains($0) }
    }
}
