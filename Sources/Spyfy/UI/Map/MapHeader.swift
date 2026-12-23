//
//  MapHeader.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import SwiftUI

struct MapHeader: View {
    let tabs: MapTabs
    let onSearch: () -> Void
    let onInfo: () -> Void
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Text("Screens").font(.system(size: 30, weight: .bold)).tracking(-0.9)
                    .lineLimit(1).minimumScaleFactor(0.7)
                Spacer()
                RoundButton(symbol: "magnifyingglass", label: "Find a screen", action: onSearch)
                if !tabs.graph.nodes.isEmpty { ShareMenu(tabs: tabs) }
                RoundButton(symbol: "info", label: "How to read the map", action: onInfo)
                RoundButton(symbol: "xmark", label: "Close", action: onClose)
            }
            HStack(spacing: 4) {
                Text(screenCount).foregroundStyle(Color(.textSecondary))
                if !tabs.leaks.isEmpty {
                    Text("· \(tabs.leaks.count) didn't close").foregroundStyle(Color(.leak))
                }
            }
            .font(.system(size: 13.5))
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
    }

    private var screenCount: String {
        let count = tabs.graph.nodes.count
        return count == 1 ? "1 screen" : "\(count) screens"
    }
}
