//
//  ScreenSheet.swift
//  Spyfy
//
//  Created by BOniani on 21/12/2026.
//

import SwiftUI

/// What one screen is: where it lives, how you got there, and how often it was opened.
struct ScreenSheet: View {
    let graph: ScreenGraph
    let name: String
    /// The screen's tab name, if the app has a tab bar.
    let tab: String?
    let tabCount: Int
    /// The screen's tab, counted from 1.
    let tabNumber: Int?
    /// How many copies are still in memory after the screen left.
    let leaked: Int

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                title
                if leaked > 0 { leak }
                section("WHERE IT LIVES") { place }
                section("HOW YOU GOT HERE") {
                    Text(graph.explanation(of: name, tab: tab))
                        .font(.system(size: 15.5)).lineSpacing(4)
                        .foregroundStyle(Color(hex: 0xD6D8E2))
                        .fixedSize(horizontal: false, vertical: true)
                }
                stats
            }
            .padding(20)
        }
        .background(Color(hex: 0x171A24).ignoresSafeArea())
        .foregroundStyle(Palette.text)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .environment(\.colorScheme, .dark)
    }

    private var title: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 8) {
                Text(ScreenName.breakable(name)).font(.system(size: 28, weight: .bold))
                    .lineLimit(3).minimumScaleFactor(0.7)
                    .accessibilityLabel(name)
                if graph.current == name {
                    Text("You are here")
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundStyle(Color(hex: 0x0E1016))
                        .padding(.horizontal, 9).padding(.vertical, 4)
                        .background(RoundedRectangle(cornerRadius: 9).fill(Color(hex: 0xF2F3F7)))
                }
            }
            Spacer()
            RoundButton(symbol: "xmark", label: "Close") { dismiss() }
        }
    }

    private var leak: some View {
        section("DIDN'T CLOSE") {
            VStack(alignment: .leading, spacing: 14) {
                Text(ScreenGraph.leakExplanation(of: name, copies: leaked))
                    .font(.system(size: 15.5)).lineSpacing(4)
                Text("What to check").font(.system(size: 14, weight: .bold))
                ForEach(ScreenGraph.leakChecks, id: \.title) { check in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(check.title).font(.system(size: 14, weight: .semibold))
                        Text(check.text).font(.system(size: 14)).foregroundStyle(Color(hex: 0xD6D8E2))
                    }
                }
                Text("To see exactly what holds it, open Debug Memory Graph in Xcode's debug bar and search for the screen's name.")
                    .font(.system(size: 13)).foregroundStyle(Palette.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 18).fill(Palette.leak.opacity(0.1)))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Palette.leak.opacity(0.5), lineWidth: 1))
        }
    }

    /// The tab bar, the tab, then every screen from the tab's first screen down to this one.
    private var place: some View {
        VStack(alignment: .leading, spacing: 0) {
            let steps = graph.path(to: name)
            let indent = tab == nil ? 0 : 2
            if let tab {
                placeRow(depth: 0, symbol: "dock.rectangle", title: "Tab bar", detail: nil, color: Color(hex: 0xB4C3FF))
                placeRow(depth: 1, symbol: "circle.fill", title: "\(tab) tab",
                         detail: tabNumber.map { "tab \($0) of \(tabCount)" },
                         color: tabNumber.map { Palette.tabColor($0 - 1) } ?? Palette.tabColors[0])
            }
            ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                let isLast = index == steps.count - 1
                placeRow(depth: indent + index, mark: Palette.mark(step.kind), title: step.name,
                         detail: step.kind == .root ? "first screen" : Palette.label(step.kind),
                         kind: step.kind, isThis: isLast)
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18).fill(Color.white.opacity(0.04)))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.white.opacity(0.08), lineWidth: 1))
    }

    private var stats: some View {
        let node = graph.node(name)
        return HStack(spacing: 8) {
            stat(node.map { "\($0.visits)×" } ?? "–", "opened")
            stat(node.map { $0.firstSeen.formatted(.relative(presentation: .named)) } ?? "–", "first seen")
        }
    }

    // MARK: - Pieces

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.system(size: 11.5, weight: .semibold)).tracking(0.6).foregroundStyle(Palette.secondary)
            content()
        }
    }

    private func placeRow(depth: Int, symbol: String, title: String, detail: String?, color: Color) -> some View {
        row(depth: depth, title: title, detail: detail, bold: false) {
            Image(systemName: symbol).font(.system(size: symbol == "circle.fill" ? 9 : 14, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 28, height: 28)
                .background(RoundedRectangle(cornerRadius: 9).fill(color.opacity(0.16)))
        }
    }

    private func placeRow(depth: Int, mark: String, title: String, detail: String, kind: ScreenEvent.Kind, isThis: Bool) -> some View {
        row(depth: depth, title: title, detail: detail, bold: isThis) {
            Text(mark).font(.system(size: 12, weight: .heavy))
                .foregroundStyle(isThis ? Color(hex: 0x0E1016) : Palette.line(kind).color)
                .frame(width: 28, height: 28)
                .background(RoundedRectangle(cornerRadius: 9).fill(isThis ? Color(hex: 0xF2F3F7) : Palette.chip(kind)))
        }
    }

    private func row(depth: Int, title: String, detail: String?, bold: Bool, @ViewBuilder icon: () -> some View) -> some View {
        HStack(spacing: 10) {
            icon()
            Text(title).font(.system(size: 14, weight: bold ? .bold : .semibold)).lineLimit(1).minimumScaleFactor(0.8)
            if let detail {
                Text(detail).font(.system(size: 12)).foregroundStyle(Palette.secondary).lineLimit(1)
            }
        }
        .frame(height: 40)
        .padding(.leading, CGFloat(min(depth, 5)) * 18)
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.system(size: 19, weight: .bold)).lineLimit(1).minimumScaleFactor(0.6)
            Text(label).font(.system(size: 12)).foregroundStyle(Palette.secondary)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.white.opacity(0.05)))
    }
}
