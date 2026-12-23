//
//  MapTabs.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import SwiftUI

@MainActor
struct MapTabs {
    let graph: ScreenGraph
    let items: [TabItem]
    let index: [String: Int]
    let leaks: [String: Int]

    init(_ tracker: ScreenTracker) {
        graph = tracker.graph
        items = tracker.tabs
        index = tracker.tabIndex
        leaks = tracker.leaks
    }

    /// Screens shown outside the tab bar, such as a sign-in flow before it appears.
    var otherSections: [String] {
        items.isEmpty ? [] : graph.sections.filter { index[$0] == nil }
    }

    /// The tab bar's buttons, plus "Other" when some screens live outside the tab bar.
    var cells: [TabItem] {
        items + (otherSections.isEmpty ? [] : [TabItem(title: "Other", image: UIImage(systemName: "square.on.square"))])
    }

    var visitedCells: Set<Int> {
        Set(index.values).union(otherSections.isEmpty ? [] : [items.count])
    }

    var leakingCells: Set<Int> {
        Set(leaks.keys.compactMap(cell(of:)))
    }

    func cell(of screen: String) -> Int? {
        guard let node = graph.node(screen) else { return nil }
        return index[node.section] ?? (items.isEmpty ? nil : items.count)
    }

    func section(of tab: Int) -> String? {
        index.first { $0.value == tab }?.key
    }

    /// Counted from 1.
    func number(of screen: String) -> Int? {
        graph.node(screen).flatMap { index[$0.section] }.map { $0 + 1 }
    }

    func name(of screen: String) -> String? {
        guard let number = number(of: screen), number <= items.count else { return nil }
        let title = items[number - 1].title
        return title.isEmpty ? "tab \(number)" : title
    }

    func color(of screen: String) -> Color {
        Theme.tabColor(number(of: screen).map { $0 - 1 } ?? 0)
    }
}
