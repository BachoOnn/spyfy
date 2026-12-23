//
//  ScreenSheet.swift
//  Spyfy
//
//  Created by BOniani on 21/12/2026.
//

import SwiftUI

struct ScreenSheet: View {
    let name: String
    let tabs: MapTabs

    @Environment(\.dismiss) private var dismiss

    private var graph: ScreenGraph { tabs.graph }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                title
                if let copies = tabs.leaks[name], copies > 0 { LeakCard(name: name, copies: copies) }
                DetailSection("WHERE IT LIVES") { PlaceCard(name: name, tabs: tabs) }
                DetailSection("HOW YOU GOT HERE") {
                    Text(graph.explanation(of: name, tab: tabs.name(of: name)))
                        .font(.system(size: 15.5)).lineSpacing(4)
                        .foregroundStyle(Color(.textBody))
                        .fixedSize(horizontal: false, vertical: true)
                }
                stats
            }
            .padding(20)
        }
        .background(Color(.card).ignoresSafeArea())
        .foregroundStyle(Color(.textPrimary))
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .environment(\.colorScheme, .dark)
    }

    private var title: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 8) {
                Text(ScreenName.breakable(name)).font(.system(size: 28, weight: .bold))
                    .lineLimit(3).minimumScaleFactor(0.7)
                    .accessibilityLabel(name)
                if graph.current == name {
                    Text("You are here")
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundStyle(Color(.textOnLight))
                        .padding(.horizontal, 9).padding(.vertical, 4)
                        .background(RoundedRectangle(cornerRadius: 9).fill(Color(.textPrimary)))
                }
            }
            Spacer()
            RoundButton(symbol: "xmark", label: "Close") { dismiss() }
        }
    }

    private var stats: some View {
        let node = graph.node(name)
        return HStack(spacing: 8) {
            StatTile(value: node.map { "\($0.visits)×" } ?? "–", label: "opened")
            StatTile(value: node.map { $0.firstSeen.formatted(.relative(presentation: .named)) } ?? "–", label: "first seen")
        }
    }
}
