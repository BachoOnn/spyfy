//
//  SearchRow.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import SwiftUI

struct SearchRow: View {
    let name: String
    let query: String
    let opener: ScreenGraph.Opener?
    let tab: String?
    let color: Color
    let action: () -> Void

    static let height: CGFloat = 58

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                KindChip(kind: opener?.kind ?? .root, tabColor: color)
                VStack(alignment: .leading, spacing: 2) {
                    highlightedName.font(.system(size: 15)).lineLimit(1).minimumScaleFactor(0.75)
                    HStack(spacing: 6) {
                        Circle().fill(color).frame(width: 7, height: 7)
                        Text(place).font(.system(size: 12)).foregroundStyle(Color(.textSecondary)).lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "arrow.up.right").font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color(.textTertiary))
            }
            .padding(.horizontal, 16)
            .frame(height: Self.height)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .top) { Divider().overlay(.white.opacity(0.06)) }
    }

    private var highlightedName: Text {
        let plain = Color(.icon)
        guard let range = name.range(of: query.trimmingCharacters(in: .whitespaces), options: .caseInsensitive) else {
            return Text(name).foregroundColor(plain)
        }
        return Text(name[..<range.lowerBound]).foregroundColor(plain)
            + Text(name[range]).bold().foregroundColor(.white)
            + Text(name[range.upperBound...]).foregroundColor(plain)
    }

    private var place: String {
        let how = opener.map { "\($0.kind.label) from \($0.screen)" } ?? "first screen"
        return [tab.map { "\($0) tab" }, how].compactMap { $0 }.joined(separator: " · ")
    }
}
