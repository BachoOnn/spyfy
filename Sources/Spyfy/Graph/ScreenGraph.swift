//
//  ScreenGraph.swift
//  Spyfy
//
//  Created by BOniani on 21/12/2026.
//

import Foundation

/// The map of screens built from screen events: which screens were shown, how often,
/// and how each one led to the next.
struct ScreenGraph {
    struct Node: Equatable {
        let name: String
        /// How many times the screen was opened. Coming back to it does not count.
        var visits: Int
        let firstSeen: Date
        /// The first screen of the tab this screen lives in. Sheets and full screens
        /// live in the tab of the screen that opened them.
        let section: String
    }

    struct Edge: Equatable {
        let from: String
        let to: String
        /// `push`, `sheet` or `fullScreen`.
        let kind: ScreenEvent.Kind
        var count: Int
    }

    /// Every screen, in the order it was first seen.
    private(set) var nodes: [Node] = []
    private(set) var edges: [Edge] = []
    /// The first screen of each tab, in the order the tabs were first seen.
    private(set) var sections: [String] = []
    /// The screen the app is showing now, as far as the events tell.
    private(set) var current: String?

    /// For each screen, the screen it was first opened from and how.
    private var openedFrom: [String: (screen: String, kind: ScreenEvent.Kind)] = [:]
    /// For each screen, where it was opened from the last time. Leaving it goes back there:
    /// a sheet shared by two screens closes to the one that opened it now, not the first one.
    private var lastOpenedFrom: [String: (screen: String, kind: ScreenEvent.Kind)] = [:]

    init(events: [ScreenEvent] = []) {
        events.forEach { add($0) }
    }

    func node(_ name: String) -> Node? {
        nodes.first { $0.name == name }
    }

    /// The screen this one was first opened from, and how. `nil` for the first screen of a tab.
    func opener(of name: String) -> (screen: String, kind: ScreenEvent.Kind)? {
        openedFrom[name]
    }

    mutating func add(_ event: ScreenEvent) {
        let screen = event.screen
        switch event.kind {
        case .root:
            visit(screen, date: event.date, section: screen)
            current = screen

        case .tab:
            // Switching back to a tab shows a screen already on the map; that is not a new visit.
            if node(screen) == nil { visit(screen, date: event.date, section: screen) }
            current = screen

        case .push, .sheet, .fullScreen:
            guard let from = current, from != screen else {
                visit(screen, date: event.date, section: screen)
                current = screen
                return
            }
            visit(screen, date: event.date, section: node(from)?.section ?? from)
            link(from, to: screen, kind: event.kind)
            lastOpenedFrom[screen] = (from, event.kind)
            // A tab's first screen stays at the top of its tree, even if it's opened again from below.
            if openedFrom[screen] == nil, sections.contains(screen) == false {
                openedFrom[screen] = (from, event.kind)
            }
            current = screen

        case .pop:
            if current == screen, let back = lastOpenedFrom[screen]?.screen { current = back }

        case .dismiss:
            // UIKit may report the screen underneath before the dismiss; then there is nothing to do.
            guard current == screen else { return }
            // A presented navigation stack closes as one, so go back past the screens pushed
            // inside it to the screen that opened the sheet or full screen.
            var top = screen
            var passed: Set<String> = []
            while passed.insert(top).inserted, let opened = lastOpenedFrom[top], opened.kind == .push { top = opened.screen }
            if let presenter = lastOpenedFrom[top]?.screen { current = presenter }

        case .reappear:
            // A screen seen for the first time without being pushed or presented, for example
            // after the app swaps its window's root, starts a new section.
            if node(screen) == nil { visit(screen, date: event.date, section: screen) }
            current = screen
        }
    }

    /// Corrects the current screen when the app itself tells more than the events do.
    mutating func settle(on screen: String) {
        if screen != current, node(screen) != nil { current = screen }
    }

    // MARK: - Private

    private mutating func visit(_ name: String, date: Date, section: String) {
        if let index = nodes.firstIndex(where: { $0.name == name }) {
            nodes[index].visits += 1
            return
        }
        nodes.append(Node(name: name, visits: 1, firstSeen: date, section: section))
        if section == name { sections.append(name) }
    }

    private mutating func link(_ from: String, to: String, kind: ScreenEvent.Kind) {
        if let index = edges.firstIndex(where: { $0.from == from && $0.to == to && $0.kind == kind }) {
            edges[index].count += 1
        } else {
            edges.append(Edge(from: from, to: to, kind: kind, count: 1))
        }
    }
}
