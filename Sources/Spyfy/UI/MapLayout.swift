//
//  MapLayout.swift
//  Spyfy
//
//  Created by BOniani on 21/12/2026.
//

import CoreGraphics

/// Where each screen of one tab sits on the map: a top-down tree, one row per step away
/// from the tab's first screen, never wider than the map.
struct MapLayout {
    struct Box: Equatable {
        let name: String
        /// How the screen was first opened: `root`, `push`, `sheet` or `fullScreen`.
        let kind: ScreenEvent.Kind
        let visits: Int
        let frame: CGRect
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
    static let minBoxWidth: CGFloat = 150
    static let maxBoxWidth: CGFloat = 170

    private(set) var boxes: [Box] = []
    private(set) var lines: [Line] = []
    private(set) var height: CGFloat = 0

    init(graph: ScreenGraph, section: String, width: CGFloat) {
        let names = graph.nodes.filter { $0.section == section }.map(\.name)
        guard names.contains(section) else { return }

        // Each screen hangs under the screen it was first opened from.
        var parent: [String: (name: String, kind: ScreenEvent.Kind)] = [:]
        for edge in graph.edges where edge.to != section && parent[edge.to] == nil && names.contains(edge.from) {
            parent[edge.to] = (edge.from, edge.kind)
        }
        var children: [String: [String]] = [:]
        for name in names where name != section {
            guard let opener = parent[name]?.name else { continue }
            children[opener, default: []].append(name)
        }

        // Rows by distance from the tab's first screen, siblings kept together.
        var levels: [[String]] = [[section]]
        while let last = levels.last {
            let next = last.flatMap { children[$0] ?? [] }
            if next.isEmpty { break }
            levels.append(next)
        }

        let usable = width - Self.padding * 2
        let perRow = max(1, Int((usable + Self.columnGap) / (Self.minBoxWidth + Self.columnGap)))
        var frames: [String: CGRect] = [:]
        var y: CGFloat = 0
        for level in levels {
            for start in stride(from: 0, to: level.count, by: perRow) {
                let row = Array(level[start..<min(start + perRow, level.count)])
                let slot = (usable - Self.columnGap * CGFloat(perRow - 1)) / CGFloat(perRow)
                let boxWidth = min(Self.maxBoxWidth, row.count == 1 ? Self.maxBoxWidth : slot)
                let rowWidth = CGFloat(row.count) * slot + CGFloat(row.count - 1) * Self.columnGap
                var x = Self.padding + (usable - rowWidth) / 2
                for name in row {
                    let centerX = x + slot / 2
                    frames[name] = CGRect(x: centerX - boxWidth / 2, y: y, width: boxWidth, height: Self.boxHeight)
                    x += slot + Self.columnGap
                }
                y += Self.boxHeight + Self.rowGap
            }
        }
        height = y - Self.rowGap

        for level in levels {
            for name in level {
                guard let frame = frames[name] else { continue }
                let opened = parent[name]
                let kind = name == section ? .root : opened?.kind ?? .push
                boxes.append(Box(name: name, kind: kind, visits: graph.node(name)?.visits ?? 0, frame: frame))
                if let opener = opened?.name, let from = frames[opener] {
                    lines.append(Line(
                        from: CGPoint(x: from.midX, y: from.maxY),
                        to: CGPoint(x: frame.midX, y: frame.minY),
                        kind: kind
                    ))
                }
            }
        }
    }
}
