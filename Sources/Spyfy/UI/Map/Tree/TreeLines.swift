//
//  TreeLines.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import SwiftUI

struct TreeLines: View {
    let layout: MapLayout
    let top: CGFloat
    let color: Color
    let linkX: CGFloat?

    var body: some View {
        Canvas { context, _ in
            if let linkX, let root = layout.boxes.first {
                drawLink(from: linkX, to: root, in: context)
            }
            for line in layout.lines {
                draw(line, in: context)
            }
        }
    }

    private func drawLink(from x: CGFloat, to root: MapLayout.Box, in context: GraphicsContext) {
        let end = CGPoint(x: root.frame.midX, y: top)
        var path = Path()
        path.move(to: CGPoint(x: x, y: 0))
        path.addCurve(to: end, control1: CGPoint(x: x, y: 20), control2: CGPoint(x: end.x, y: 14))
        context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [1, 5]))
    }

    private func draw(_ line: MapLayout.Line, in context: GraphicsContext) {
        let from = CGPoint(x: line.from.x, y: line.from.y + top)
        let to = CGPoint(x: line.to.x, y: line.to.y + top)
        // Bend just above the screen, so the line runs straight between the boxes it passes.
        let bend = to.y - MapLayout.rowGap / 2
        var path = Path()
        path.move(to: from)
        path.addLine(to: CGPoint(x: from.x, y: bend - MapLayout.rowGap / 2 + 4))
        path.addCurve(to: to, control1: CGPoint(x: from.x, y: bend), control2: CGPoint(x: to.x, y: bend))
        context.stroke(path, with: .color(line.kind.color), style: line.kind.lineStyle)

        let comesFromRight = to.x < from.x
        let label = Text(line.kind.label).font(.system(size: 10.5, weight: .medium))
            .foregroundColor(line.kind == .push ? Color(.textTertiary) : line.kind.color)
        context.draw(label, at: CGPoint(x: to.x + (comesFromRight ? -8 : 8), y: to.y - 10),
                     anchor: comesFromRight ? .trailing : .leading)
    }
}
