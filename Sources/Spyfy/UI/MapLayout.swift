//
//  MapLayout.swift
//  Spyfy
//
//  Created by BOniani on 21/12/2026.
//

import CoreGraphics

/// Where each screen of one tab sits on the map: a top-down tree, never wider than the map.
///
/// A screen sits in the middle with the screens it opened in rows of two below it, so its line
/// runs down between them and never through a box. The last one that opened more screens goes
/// on below. The others get their own part further down, starting with their name again.
struct MapLayout {
    struct Box: Equatable, Identifiable {
        let name: String
        /// How the screen was first opened: `root`, `push`, `sheet` or `fullScreen`.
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

    private(set) var boxes: [Box] = []
    private(set) var lines: [Line] = []
    private(set) var height: CGFloat = 0

    init(graph: ScreenGraph, section: String, width: CGFloat) {
        let names = graph.nodes.filter { $0.section == section }.map(\.name)
        guard names.contains(section) else { return }

        // Each screen hangs under the screen it was first opened from.
        var parent: [String: (name: String, kind: ScreenEvent.Kind)] = [:]
        var children: [String: [String]] = [:]
        for name in names where name != section {
            guard let opener = graph.opener(of: name), names.contains(opener.screen) else { continue }
            parent[name] = (opener.screen, opener.kind)
            children[opener.screen, default: []].append(name)
        }

        let boxWidth = min(Self.maxBoxWidth, (width - Self.padding * 2 - Self.columnGap) / 2)
        let middle = width / 2
        let sides = [middle - (boxWidth + Self.columnGap) / 2, middle + (boxWidth + Self.columnGap) / 2]
        var y: CGFloat = 0

        /// Adds a row of screens, each hanging under the box of the screen that opened it.
        func addRow(_ row: [(name: String, x: CGFloat, under: CGRect?)], isRepeat: Bool = false) -> [CGRect] {
            let frames = row.map { item in
                let frame = CGRect(x: item.x - boxWidth / 2, y: y, width: boxWidth, height: Self.boxHeight)
                let kind = parent[item.name]?.kind ?? .root
                boxes.append(Box(name: item.name, kind: kind, visits: graph.node(item.name)?.visits ?? 0,
                                 frame: frame, isRepeat: isRepeat))
                if let from = item.under {
                    lines.append(Line(from: CGPoint(x: from.midX, y: from.maxY),
                                      to: CGPoint(x: frame.midX, y: frame.minY), kind: kind))
                }
                return frame
            }
            y += Self.boxHeight + Self.rowGap
            return frames
        }

        /// Whether a screen leads to just one next screen, and so on to the end.
        func isChain(_ name: String) -> Bool {
            guard let next = children[name] else { return true }
            return next.count == 1 && isChain(next[0])
        }

        var parts = [section]
        while !parts.isEmpty {
            var top = parts.removeFirst()
            var frame = addRow([(top, middle, nil)], isRepeat: top != section)[0]
            while let opened = children[top] {
                let busy = opened.filter { children[$0] != nil }
                // Two screens with one straight path each fit next to each other.
                let pair = busy.count == 2 && busy.allSatisfy(isChain) ? busy : []
                let last = pair.isEmpty ? busy.last : nil
                let others = opened.filter { $0 != last && !pair.contains($0) }
                for start in stride(from: 0, to: others.count, by: 2) {
                    let row = others[start..<min(start + 2, others.count)]
                    // A single screen sits in the middle, unless a line has to pass there.
                    let places = row.count == 1 && busy.isEmpty ? [middle] : sides
                    _ = addRow(zip(row, places).map { ($0, $1, frame) })
                }
                var columns = zip(pair, sides).map { (name: $0, x: $1, under: Optional(frame)) }
                while !columns.isEmpty {
                    let frames = addRow(columns)
                    columns = zip(columns, frames).compactMap { column, frame in
                        children[column.name].map { ($0[0], column.x, frame) }
                    }
                }
                guard let last else { break }
                parts += busy.dropLast()
                frame = addRow([(last, middle, frame)])[0]
                top = last
            }
        }
        height = y - Self.rowGap
    }
}
