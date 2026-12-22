//
//  MapPicture.swift
//  Spyfy
//
//  Created by BOniani on 22/12/2026.
//

import SwiftUI

/// The whole map as a PNG, with the tabs next to each other. Drawn only when the user shares it.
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

    static let maxPixels: CGFloat = 8000

    /// Shown next to the title in the share sheet.
    @MainActor
    static let icon: Image = {
        let icon = Image(systemName: "point.3.connected.trianglepath.dotted")
            .font(.system(size: 44, weight: .semibold)).foregroundStyle(Color(hex: 0xB4C3FF))
            .frame(width: 100, height: 100).background(Color(hex: 0x171A24))
        let renderer = ImageRenderer(content: icon)
        renderer.scale = 3
        return Image(uiImage: renderer.uiImage ?? UIImage())
    }()

    @MainActor
    func png() -> Data? {
        let renderer = ImageRenderer(content: PictureView(picture: self))
        // An image with more pixels than the graphics chip allows comes out empty.
        renderer.render { size, _ in
            renderer.scale = min(2, Self.maxPixels / max(size.width, size.height, 1))
        }
        return renderer.uiImage?.pngData()
    }
}

private struct PictureView: View {
    let picture: MapPicture

    private static let width: CGFloat = 390

    var body: some View {
        VStack(alignment: .leading, spacing: 32) {
            Text("Screens").font(.system(size: 30, weight: .bold)).padding(.horizontal, 20)
            HStack(alignment: .top, spacing: 0) {
                ForEach(picture.parts, id: \.section) { part in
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
        }
        .padding(.vertical, 28)
        .background(Palette.background)
        .foregroundStyle(Palette.text)
        .environment(\.colorScheme, .dark)
    }
}
