//
//  ShareMenu.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import SwiftUI

struct ShareMenu: View {
    let tabs: MapTabs

    var body: some View {
        Menu {
            ShareLink(item: picture, preview: SharePreview("Screen map", image: MapPicture.icon)) {
                Label("Picture", systemImage: "photo")
            }
            ShareLink(item: tabs.graph.mermaid(titles: titles, leaks: Set(tabs.leaks.keys))) {
                Label("Mermaid text", systemImage: "text.alignleft")
            }
        } label: {
            RoundIcon(symbol: "square.and.arrow.up")
        }
        .accessibilityLabel("Share the map")
    }

    private var titles: [String: String] {
        Dictionary(uniqueKeysWithValues: tabs.graph.sections.compactMap { section in
            tabs.name(of: section).map { (section, $0) }
        })
    }

    /// Tabs in the order of the tab bar, then the sections outside it.
    private var picture: MapPicture {
        let parts = tabs.graph.sections
            .map { ($0, tabs.cell(of: $0) ?? 0) }
            .sorted { $0.1 < $1.1 }
            .map { MapPicture.Part(section: $0, title: tabs.name(of: $0), color: Theme.tabColor($1)) }
        return MapPicture(graph: tabs.graph, parts: parts, leaks: Set(tabs.leaks.keys))
    }
}
