//
//  MapPicture.swift
//  Spyfy
//
//  Created by BOniani on 22/12/2026.
//

import SwiftUI

/// The whole map as a PNG, every tab below the other. Drawn only when the user shares it.
struct MapPicture: Transferable {
    /// The first screen of a tab, with the tab's name and color.
    struct Part {
        let section: String
        let title: String?
        let color: Color
    }

    let graph: ScreenGraph
    let parts: [Part]
    let leaks: Set<String>

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { picture in
            guard let data = await picture.png() else { throw CocoaError(.fileWriteUnknown) }
            return data
        }
        .suggestedFileName("Screens.png")
    }

    @MainActor
    func png() -> Data? {
        let renderer = ImageRenderer(content: PictureView(picture: self))
        renderer.scale = 2
        return renderer.uiImage?.pngData()
    }
}

private struct PictureView: View {
    let picture: MapPicture

    private static let width: CGFloat = 390

    var body: some View {
        VStack(alignment: .leading, spacing: 32) {
            Text("Screens").font(.system(size: 30, weight: .bold)).padding(.horizontal, 20)
            ForEach(picture.parts, id: \.section) { part in
                VStack(alignment: .leading, spacing: 0) {
                    if let title = part.title {
                        Text(title).font(.system(size: 17, weight: .bold)).foregroundStyle(part.color)
                            .padding(.horizontal, 20)
                    }
                    TreeView(layout: MapLayout(graph: picture.graph, section: part.section, width: Self.width),
                             current: nil, leaking: picture.leaks, glowing: nil, color: part.color, linkX: nil) { _ in }
                }
            }
        }
        .padding(.vertical, 28)
        .frame(width: Self.width)
        .background(Palette.background)
        .foregroundStyle(Palette.text)
        .environment(\.colorScheme, .dark)
    }
}
