//
//  MapLayout.swift
//  Spyfy
//
//  Created by BOniani on 21/12/2026.
//

import CoreGraphics

/// Where each screen of one tab sits on the map: a top-down tree, never wider than the map.
struct MapLayout {
    struct Box: Equatable, Identifiable {
        let name: String
        let kind: ScreenEvent.Kind
        let visits: Int
        let frame: CGRect
        /// Already on the map further up; shown again on top of the screens it opened.
        var isRepeat = false

        var id: String { isRepeat ? "\(name) again" : name }
    }

    struct Line: Equatable {
        let from: CGPoint
        let to: CGPoint
        let kind: ScreenEvent.Kind
    }

    static let boxHeight: CGFloat = 44
    static let rowGap: CGFloat = 56
    static let padding: CGFloat = 16
    static let columnGap: CGFloat = 16
    static let maxBoxWidth: CGFloat = 220

    let boxes: [Box]
    let lines: [Line]
    let height: CGFloat

    init(graph: ScreenGraph, section: String, width: CGFloat) {
        var builder = MapLayoutBuilder(graph: graph, section: section, width: width)
        builder.build()
        boxes = builder.boxes
        lines = builder.lines
        height = builder.height
    }
}
