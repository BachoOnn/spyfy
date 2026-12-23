//
//  PictureView.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import SwiftUI

struct PictureView: View {
    let picture: MapPicture

    private static let width: CGFloat = 390

    var body: some View {
        VStack(alignment: .leading, spacing: 32) {
            Text("Screens").font(.system(size: 30, weight: .bold)).padding(.horizontal, 20)
            HStack(alignment: .top, spacing: 0) {
                ForEach(picture.parts, id: \.section) { tab($0) }
            }
        }
        .padding(.vertical, 28)
        .background(Theme.background)
        .foregroundStyle(Color(.textPrimary))
        .environment(\.colorScheme, .dark)
    }

    private func tab(_ part: MapPicture.Part) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if let title = part.title {
                Text(title).font(.system(size: 17, weight: .bold)).foregroundStyle(part.color)
                    .padding(.horizontal, 20)
            }
            TreeView(layout: MapLayout(graph: picture.graph, section: part.section, width: Self.width),
                     current: nil, leaking: picture.leaks, glowing: nil, color: part.color, linkX: nil) { _ in }
        }
        .frame(width: Self.width)
    }
}
