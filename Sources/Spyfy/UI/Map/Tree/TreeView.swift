//
//  TreeView.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import SwiftUI

struct TreeView: View {
    let layout: MapLayout
    let current: String?
    let leaking: Set<String>
    /// Lights up for a moment after jumping to it from search.
    let glowing: String?
    let color: Color
    /// Where the tab bar button sits, for the dotted link to the first screen.
    let linkX: CGFloat?
    let onTap: (String) -> Void

    private static let top: CGFloat = 36

    var body: some View {
        ZStack(alignment: .topLeading) {
            TreeLines(layout: layout, top: Self.top, color: color, linkX: linkX)
            ForEach(layout.boxes) { box in
                Button { onTap(box.name) } label: { screenBox(box) }
                    .buttonStyle(.plain)
                    .frame(width: box.frame.width, height: box.frame.height)
                    .offset(x: box.frame.minX, y: box.frame.minY + Self.top)
                    .id(box.id)
            }
        }
        .frame(height: layout.height + Self.top, alignment: .topLeading)
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    private func screenBox(_ box: MapLayout.Box) -> some View {
        ScreenBox(box: box,
                  isCurrent: box.name == current && !box.isRepeat,
                  isLeaking: leaking.contains(box.name) && !box.isRepeat,
                  isGlowing: box.name == glowing && !box.isRepeat,
                  color: color)
    }
}
