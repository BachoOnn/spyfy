//
//  MapLayoutBuilder.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import CoreGraphics

/// Places screens row by row, so that no line ever crosses a box.
struct MapLayoutBuilder {
    private typealias Place = (name: String, x: CGFloat, under: CGRect?)

    private(set) var boxes: [MapLayout.Box] = []
    private(set) var lines: [MapLayout.Line] = []
    private(set) var height: CGFloat = 0

    private let graph: ScreenGraph
    private let section: String
    private let boxWidth: CGFloat
    private let middle: CGFloat
    private let sides: [CGFloat]
    private var children: [String: [String]] = [:]
    private var kinds: [String: ScreenEvent.Kind] = [:]
    private var y: CGFloat = 0

    init(graph: ScreenGraph, section: String, width: CGFloat) {
        self.graph = graph
        self.section = section
        boxWidth = min(MapLayout.maxBoxWidth, (width - MapLayout.padding * 2 - MapLayout.columnGap) / 2)
        middle = width / 2
        let offset = (boxWidth + MapLayout.columnGap) / 2
        sides = [middle - offset, middle + offset]
    }

    mutating func build() {
        let names = graph.nodes.filter { $0.section == section }.map(\.name)
        guard names.contains(section) else { return }
        for name in names where name != section {
            guard let opener = graph.opener(of: name), names.contains(opener.screen) else { continue }
            kinds[name] = opener.kind
            children[opener.screen, default: []].append(name)
        }

        var parts = [section]
        while !parts.isEmpty {
            parts += addPart(from: parts.removeFirst())
        }
        height = y - MapLayout.rowGap
    }

    /// Draws a screen and everything below it, and returns the screens that need their own part.
    private mutating func addPart(from start: String) -> [String] {
        var left: [String] = []
        var top = start
        var frame = addRow([(top, middle, nil)], isRepeat: top != section)[0]
        while let opened = children[top] {
            let busy = opened.filter { children[$0] != nil }
            // Two screens with one straight path each fit next to each other.
            let pair = busy.count == 2 && busy.allSatisfy(isChain) ? busy : []
            let last = pair.isEmpty ? busy.last : nil
            addPairs(opened.filter { $0 != last && !pair.contains($0) }, under: frame, keepsMiddleFree: !busy.isEmpty)
            addColumns(pair, under: frame)
            guard let last else { break }
            left += busy.dropLast()
            frame = addRow([(last, middle, frame)])[0]
            top = last
        }
        return left
    }

    private mutating func addPairs(_ names: [String], under frame: CGRect, keepsMiddleFree: Bool) {
        for start in stride(from: 0, to: names.count, by: 2) {
            let row = names[start..<min(start + 2, names.count)]
            let places = row.count == 1 && !keepsMiddleFree ? [middle] : sides
            _ = addRow(zip(row, places).map { ($0, $1, frame) })
        }
    }

    private mutating func addColumns(_ names: [String], under frame: CGRect) {
        var columns: [Place] = zip(names, sides).map { ($0, $1, frame) }
        while !columns.isEmpty {
            let frames = addRow(columns)
            columns = zip(columns, frames).compactMap { column, frame in
                children[column.name].map { ($0[0], column.x, frame) }
            }
        }
    }

    private mutating func addRow(_ row: [Place], isRepeat: Bool = false) -> [CGRect] {
        let frames = row.map { place in
            let frame = CGRect(x: place.x - boxWidth / 2, y: y, width: boxWidth, height: MapLayout.boxHeight)
            let kind = kinds[place.name] ?? .root
            boxes.append(MapLayout.Box(name: place.name, kind: kind, visits: graph.node(place.name)?.visits ?? 0,
                                       frame: frame, isRepeat: isRepeat))
            if let from = place.under {
                lines.append(MapLayout.Line(from: CGPoint(x: from.midX, y: from.maxY),
                                            to: CGPoint(x: frame.midX, y: frame.minY), kind: kind))
            }
            return frame
        }
        y += MapLayout.boxHeight + MapLayout.rowGap
        return frames
    }

    private func isChain(_ name: String) -> Bool {
        guard let next = children[name] else { return true }
        return next.count == 1 && isChain(next[0])
    }
}
