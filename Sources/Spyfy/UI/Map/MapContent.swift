//
//  MapContent.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import SwiftUI

struct MapContent: View {
    let tabs: MapTabs
    let shownTab: Int?
    let glowing: String?
    let width: CGFloat
    let onTap: (String) -> Void

    var body: some View {
        if tabs.graph.nodes.isEmpty {
            Note(text: "No screens yet. Move around your app and they show up here.")
        } else if tabs.items.isEmpty {
            trees(of: tabs.graph.sections, color: Theme.tabColor(0))
        } else if shownTab == tabs.items.count, !tabs.otherSections.isEmpty {
            trees(of: tabs.otherSections, color: Theme.tabColor(tabs.items.count))
        } else if let shownTab, let section = tabs.section(of: shownTab) {
            tree(of: section, color: Theme.tabColor(shownTab),
                 linkX: TabBarNode.centerX(of: shownTab, count: tabs.cells.count, width: width))
        } else {
            Note(text: "You haven't opened this tab yet. Open it in your app and its screens show up here.")
        }
    }

    private func trees(of sections: [String], color: Color) -> some View {
        VStack(spacing: 40) {
            ForEach(sections, id: \.self) { tree(of: $0, color: color, linkX: nil) }
        }
        .padding(.top, 28)
    }

    private func tree(of section: String, color: Color, linkX: CGFloat?) -> some View {
        TreeView(layout: MapLayout(graph: tabs.graph, section: section, width: width),
                 current: tabs.graph.current, leaking: Set(tabs.leaks.keys), glowing: glowing,
                 color: color, linkX: linkX, onTap: onTap)
    }
}
