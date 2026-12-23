//
//  TabBarNode.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import SwiftUI

struct TabBarNode: View {
    let tabs: [TabItem]
    let picked: Int?
    let visited: Set<Int>
    let leaking: Set<Int>
    let onPick: (Int) -> Void

    private static let inset: CGFloat = 16
    private static let padding: CGFloat = 6

    static func centerX(of index: Int, count: Int, width: CGFloat) -> CGFloat {
        let cell = (width - (inset + padding) * 2) / CGFloat(max(count, 1))
        return inset + padding + cell * (CGFloat(index) + 0.5)
    }

    var body: some View {
        HStack(spacing: 2) {
            ForEach(tabs.indices, id: \.self) { index in
                TabCell(title: tabs[index].title.isEmpty ? "Tab \(index + 1)" : tabs[index].title,
                        image: tabs[index].image, color: Theme.tabColor(index), isPicked: index == picked,
                        isVisited: visited.contains(index), isLeaking: leaking.contains(index)) { onPick(index) }
            }
        }
        .padding(Self.padding)
        .frame(height: 64)
        .background(RoundedRectangle(cornerRadius: 24).fill(Color(.bar)))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color(.accentBorder), lineWidth: 1.5))
        .overlay(alignment: .topLeading) { badge }
        .shadow(color: .black.opacity(0.35), radius: 15, y: 10)
        .padding(.horizontal, Self.inset)
    }

    private var badge: some View {
        Text("TAB BAR")
            .font(.system(size: 10.5, weight: .bold)).tracking(0.4)
            .foregroundStyle(Color(.accent))
            .padding(.horizontal, 8).frame(height: 20)
            .background(Capsule().fill(Color(.badge)))
            .overlay(Capsule().stroke(Color(.accentBorder), lineWidth: 1))
            .offset(x: 16, y: -10)
    }
}
