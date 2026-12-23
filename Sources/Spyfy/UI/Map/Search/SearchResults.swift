//
//  SearchResults.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import SwiftUI

struct SearchResults: View {
    let query: String
    let tabs: MapTabs
    let onPick: (String) -> Void
    let onCancel: () -> Void

    var body: some View {
        ZStack(alignment: .top) {
            Color(.scrim).ignoresSafeArea().onTapGesture(perform: onCancel)
            if !query.trimmingCharacters(in: .whitespaces).isEmpty {
                board(tabs.graph.search(query))
            }
        }
        .padding(.top, 70)
    }

    private func board(_ hits: [ScreenGraph.Node]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title(hits))
                .font(.system(size: 11.5, weight: .semibold)).tracking(0.6)
                .foregroundStyle(Color(.textSecondary))
                .padding(.horizontal, 16).padding(.top, 12).padding(.bottom, 6)
            list(hits)
            Text(hits.isEmpty ? "Only screens you opened are on the map." : "Tap one to jump to it on the map.")
                .font(.system(size: 12)).foregroundStyle(Color(.textTertiary))
                .padding(.horizontal, 16).padding(.vertical, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay(alignment: .top) { Divider().overlay(.white.opacity(0.06)) }
        }
        .background(RoundedRectangle(cornerRadius: 20).fill(Color(.card)))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(.white.opacity(0.1), lineWidth: 1))
        .shadow(color: .black.opacity(0.5), radius: 25, y: 20)
        .padding(.horizontal, 16)
    }

    private func list(_ hits: [ScreenGraph.Node]) -> some View {
        ScrollView {
            VStack(spacing: 0) {
                ForEach(hits, id: \.name) { node in
                    SearchRow(name: node.name, query: query, opener: tabs.graph.opener(of: node.name),
                              tab: tabs.name(of: node.name), color: tabs.color(of: node.name)) {
                        onPick(node.name)
                    }
                }
            }
        }
        // Half a row more, so it shows that the list goes on.
        .frame(maxHeight: SearchRow.height * 5.5)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func title(_ hits: [ScreenGraph.Node]) -> String {
        if hits.isEmpty { return "NO SCREENS FOUND" }
        let screens = hits.count == 1 ? "1 SCREEN" : "\(hits.count) SCREENS"
        guard !tabs.items.isEmpty else { return screens }
        let count = Set(hits.map(\.section)).count
        return screens + (count == 1 ? " IN 1 TAB" : " IN \(count) TABS")
    }
}
