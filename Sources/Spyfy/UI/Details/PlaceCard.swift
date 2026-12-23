//
//  PlaceCard.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import SwiftUI

struct PlaceCard: View {
    let name: String
    let tabs: MapTabs

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            let tab = tabs.name(of: name)
            if let tab { tabRows(tab) }
            let steps = tabs.graph.path(to: name)
            ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                screenRow(step, depth: index + (tab == nil ? 0 : 2), isThis: index == steps.count - 1)
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18).fill(.white.opacity(0.04)))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(.white.opacity(0.08), lineWidth: 1))
    }

    @ViewBuilder
    private func tabRows(_ tab: String) -> some View {
        let color = tabs.color(of: name)
        PlaceRow(depth: 0, title: "Tab bar", chip: Color(.accent).opacity(0.16)) {
            Image(systemName: "dock.rectangle").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color(.accent))
        }
        PlaceRow(depth: 1, title: "\(tab) tab", detail: tabs.number(of: name).map { "tab \($0) of \(tabs.items.count)" },
                 chip: color.opacity(0.16)) {
            Image(systemName: "circle.fill").font(.system(size: 9, weight: .semibold)).foregroundStyle(color)
        }
    }

    private func screenRow(_ step: ScreenGraph.Step, depth: Int, isThis: Bool) -> some View {
        PlaceRow(depth: depth, title: step.name, detail: step.kind.label, isBold: isThis,
                 chip: isThis ? Color(.textPrimary) : step.kind.chipColor) {
            Text(step.kind.mark).font(.system(size: 12, weight: .heavy))
                .foregroundStyle(isThis ? Color(.textOnLight) : step.kind.color)
        }
    }
}
