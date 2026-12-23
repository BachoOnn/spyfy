//
//  MapPicture.swift
//  Spyfy
//
//  Created by BOniani on 22/12/2026.
//

import SwiftUI

/// The whole map as a PNG, with the tabs next to each other. Drawn only when the user shares it.
struct MapPicture: Transferable {
    struct Part {
        let section: String
        let title: String?
        let color: Color
    }

    let graph: ScreenGraph
    let parts: [Part]
    let leaks: Set<String>

    /// Bigger pictures come out empty on some devices.
    static let maxPixels: CGFloat = 8000

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { picture in
            guard let data = await picture.png() else { throw CocoaError(.fileWriteUnknown) }
            return data
        }
        .suggestedFileName("Screens.png")
    }

    @MainActor
    static let icon: Image = {
        let icon = Image(systemName: "point.3.connected.trianglepath.dotted")
            .font(.system(size: 44, weight: .semibold)).foregroundStyle(Color(.accent))
            .frame(width: 100, height: 100).background(Color(.card))
        let renderer = ImageRenderer(content: icon)
        renderer.scale = 3
        return Image(uiImage: renderer.uiImage ?? UIImage())
    }()

    @MainActor
    func png() -> Data? {
        let renderer = ImageRenderer(content: PictureView(picture: self))
        renderer.render { size, _ in
            renderer.scale = min(2, Self.maxPixels / max(size.width, size.height, 1))
        }
        return renderer.uiImage?.pngData()
    }
}
