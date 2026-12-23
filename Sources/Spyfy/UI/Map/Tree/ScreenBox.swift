//
//  ScreenBox.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import SwiftUI

struct ScreenBox: View {
    let box: MapLayout.Box
    let isCurrent: Bool
    let isLeaking: Bool
    let isGlowing: Bool
    let color: Color

    private let shape = RoundedRectangle(cornerRadius: 14)
    private var isRoot: Bool { box.kind == .root }

    var body: some View {
        HStack(spacing: 8) {
            chip
            Text(ScreenName.label(box.name)).font(.system(size: 12, weight: .semibold))
                .lineLimit(2).minimumScaleFactor(0.75).truncationMode(.tail)
            Spacer(minLength: 0)
            Text(isCurrent ? "you" : box.isRepeat ? "↑" : "\(box.visits)×")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color(isCurrent ? .textOnLightSecondary : .textTertiary))
        }
        .padding(.leading, 6).padding(.trailing, 10).padding(.vertical, 4)
        .foregroundStyle(Color(isCurrent ? .background : .textTitle))
        .background(shape.fill(fill))
        .overlay(shape.stroke(border, style: borderStyle))
        .overlay(shape.stroke(isLeaking ? Color(.leak) : .clear, lineWidth: 2))
        .overlay(alignment: .topTrailing) { if isLeaking { leakBadge } }
        .overlay(shape.stroke(isGlowing ? color : .clear, lineWidth: 2))
        .shadow(color: isCurrent || isGlowing ? color.opacity(isGlowing ? 0.7 : 0.33) : .clear, radius: isGlowing ? 18 : 13)
        .scaleEffect(isGlowing ? 1.04 : 1)
        .animation(.easeOut(duration: 0.25), value: isGlowing)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityText)
    }

    private var chip: some View {
        isCurrent
            ? KindChip(mark: box.kind.mark, foreground: .white, background: color)
            : KindChip(kind: box.kind, tabColor: color)
    }

    private var leakBadge: some View {
        Text("!").font(.system(size: 11, weight: .heavy)).foregroundStyle(.white)
            .frame(width: 18, height: 18).background(Circle().fill(Color(.leak)))
            .offset(x: 5, y: -7)
    }

    private var fill: Color {
        if isCurrent { return Color(.textPrimary) }
        if isRoot { return Color(.cardRaised) }
        return box.isRepeat ? .clear : Color(.card)
    }

    private var border: Color {
        if isCurrent { return color.opacity(0.2) }
        return isRoot || box.isRepeat ? color.opacity(0.53) : .white.opacity(0.1)
    }

    private var borderStyle: StrokeStyle {
        StrokeStyle(lineWidth: isCurrent ? 5 : isRoot ? 1.5 : 1, dash: box.isRepeat ? [4, 4] : [])
    }

    private var accessibilityText: String {
        if box.isRepeat { return "\(box.name), continued from above" }
        return Self.spoken(name: box.name, kind: box.kind, visits: box.visits, isCurrent: isCurrent, isLeaking: isLeaking)
    }

    static func spoken(name: String, kind: ScreenEvent.Kind, visits: Int, isCurrent: Bool, isLeaking: Bool = false) -> String {
        let times = visits == 1 ? "once" : "\(visits) times"
        return "\(name), \(kind.label), opened \(times)\(isCurrent ? ", you are here" : "")\(isLeaking ? ", didn't close" : "")"
    }
}
