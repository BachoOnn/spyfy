//
//  ScreenGraph.swift
//  Spyfy
//
//  Created by BOniani on 21/12/2026.
//

import Foundation

/// The screens an app showed, how often, and how each one led to the next.
struct ScreenGraph {
    struct Node: Equatable {
        let name: String
        /// Coming back to a screen is not a visit.
        var visits: Int
        let firstSeen: Date
        /// The first screen of the tab this screen lives in.
        let section: String
    }

    typealias Opener = (screen: String, kind: ScreenEvent.Kind)

    struct Edge: Equatable {
        let from: String
        let to: String
        let kind: ScreenEvent.Kind
        var count: Int
    }

    private(set) var nodes: [Node] = []
    private(set) var edges: [Edge] = []
    /// The first screen of each tab.
    private(set) var sections: [String] = []
    private(set) var current: String?

    private var firstOpener: [String: Opener] = [:]
    /// Leaving a screen goes back here, so a sheet shared by two screens closes to the right one.
    private var lastOpener: [String: Opener] = [:]

    init(events: [ScreenEvent] = []) {
        events.forEach { add($0) }
    }

    func node(_ name: String) -> Node? {
        nodes.first { $0.name == name }
    }

    /// The screen this one was first opened from. `nil` for the first screen of a tab.
    func opener(of name: String) -> Opener? {
        firstOpener[name]
    }

    mutating func add(_ event: ScreenEvent) {
        let screen = event.screen
        switch event.kind {
        case .root:
            visit(screen, date: event.date, section: screen)
            current = screen
        case .tab, .reappear:
            if node(screen) == nil { visit(screen, date: event.date, section: screen) }
            current = screen
        case .push, .sheet, .fullScreen:
            open(screen, event)
        case .pop:
            if current == screen, let back = lastOpener[screen]?.screen { current = back }
        case .dismiss:
            // UIKit may report the screen underneath first. Then there is nothing left to do.
            if current == screen, let presenter = presenter(of: screen) { current = presenter }
        }
    }

    /// Corrects the current screen when the app tells more than the events do.
    mutating func settle(on screen: String) {
        if screen != current, node(screen) != nil { current = screen }
    }

    // MARK: - Private

    private mutating func open(_ screen: String, _ event: ScreenEvent) {
        defer { current = screen }
        guard let from = current, from != screen else {
            visit(screen, date: event.date, section: screen)
            return
        }
        visit(screen, date: event.date, section: node(from)?.section ?? from)
        link(from, to: screen, kind: event.kind)
        lastOpener[screen] = (from, event.kind)
        // A tab's first screen stays on top of its tree, even if it's opened again from below.
        if firstOpener[screen] == nil, !sections.contains(screen) {
            firstOpener[screen] = (from, event.kind)
        }
    }

    /// A navigation stack closes as one, so this goes past the screens pushed inside it.
    private func presenter(of screen: String) -> String? {
        var top = screen
        var passed: Set<String> = []
        while passed.insert(top).inserted, let opened = lastOpener[top], opened.kind == .push { top = opened.screen }
        return lastOpener[top]?.screen
    }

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
