//
//  MapView.swift
//  Spyfy
//
//  Created by BOniani on 21/12/2026.
//

import SwiftUI

/// The screen map: the app's tab bar as a picker, and the picked tab's screens as a tree.
struct MapView: View {
    @ObservedObject var tracker: ScreenTracker
    let onClose: () -> Void

    @State private var pickedTab: Int?
    @State private var showsInfo = false

    private var graph: ScreenGraph { tracker.graph }

    var body: some View {
        VStack(spacing: 0) {
            header
            if !tracker.tabs.isEmpty {
                TabBarNode(tabs: tracker.tabs, picked: shownTab, visited: Set(tracker.tabIndex.values)) { pickedTab = $0 }
                    .padding(.top, 20)
            }
            GeometryReader { proxy in
                ScrollViewReader { scroller in
                    ScrollView(.vertical, showsIndicators: false) {
                        content(width: proxy.size.width)
                            .padding(.bottom, 60)
                    }
                    .onAppear {
                        if let current = graph.current { scroller.scrollTo(current, anchor: .center) }
                    }
                }
            }
        }
        .background(Palette.background.ignoresSafeArea())
        .foregroundStyle(Palette.text)
        .environment(\.colorScheme, .dark)
        .sheet(isPresented: $showsInfo) { InfoSheet() }
    }

    // MARK: - Parts

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Screens").font(.system(size: 30, weight: .bold)).tracking(-0.9)
                Text(graph.nodes.count == 1 ? "1 screen" : "\(graph.nodes.count) screens")
                    .font(.system(size: 13.5)).foregroundStyle(Palette.secondary)
            }
            Spacer()
            RoundButton(symbol: "info", label: "How to read the map") { showsInfo = true }
            RoundButton(symbol: "xmark", label: "Close") { onClose() }
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
    }

    @ViewBuilder
    private func content(width: CGFloat) -> some View {
        if graph.nodes.isEmpty {
            Note(text: "No screens yet. Move around your app and they show up here.")
        } else if tracker.tabs.isEmpty {
            VStack(spacing: 40) {
                ForEach(graph.sections, id: \.self) { section in
                    TreeView(layout: MapLayout(graph: graph, section: section, width: width),
                             current: graph.current, color: Palette.tabColors[0], linkX: nil)
                }
            }
            .padding(.top, 28)
        } else if let tab = shownTab, let section = section(of: tab) {
            TreeView(layout: MapLayout(graph: graph, section: section, width: width),
                     current: graph.current, color: Palette.tabColor(tab),
                     linkX: TabBarNode.centerX(of: tab, count: tracker.tabs.count, width: width))
        } else {
            Note(text: "You haven't opened this tab yet. Open it in your app and its screens show up here.")
        }
    }

    /// The tab the user picked, or the tab the app is showing now.
    private var shownTab: Int? {
        if let pickedTab { return pickedTab }
        guard let current = graph.current, let section = graph.node(current)?.section else { return nil }
        return tracker.tabIndex[section]
    }

    private func section(of tab: Int) -> String? {
        tracker.tabIndex.first { $0.value == tab }?.key
    }
}

/// The app's tab bar drawn as one node. Its buttons shrink to fit and pick the tab to show.
struct TabBarNode: View {
    let tabs: [ScreenTracker.TabItem]
    let picked: Int?
    let visited: Set<Int>
    let onPick: (Int) -> Void

    static let inset: CGFloat = 16
    static let padding: CGFloat = 6

    /// The middle of a tab's button, across the full map width.
    static func centerX(of index: Int, count: Int, width: CGFloat) -> CGFloat {
        let cell = (width - (inset + padding) * 2) / CGFloat(max(count, 1))
        return inset + padding + cell * (CGFloat(index) + 0.5)
    }

    var body: some View {
        HStack(spacing: 2) {
            ForEach(tabs.indices, id: \.self) { index in
                cell(index)
            }
        }
        .padding(Self.padding)
        .frame(height: 64)
        .background(RoundedRectangle(cornerRadius: 24).fill(Palette.bar))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Palette.barBorder, lineWidth: 1.5))
        .overlay(alignment: .topLeading) {
            Text("TAB BAR")
                .font(.system(size: 10.5, weight: .bold)).tracking(0.4)
                .foregroundStyle(Color(hex: 0xB4C3FF))
                .padding(.horizontal, 8).frame(height: 20)
                .background(Capsule().fill(Color(hex: 0x0F111A)))
                .overlay(Capsule().stroke(Palette.barBorder, lineWidth: 1))
                .offset(x: 16, y: -10)
        }
        .shadow(color: .black.opacity(0.35), radius: 15, y: 10)
        .padding(.horizontal, Self.inset)
    }

    private func cell(_ index: Int) -> some View {
        let tab = tabs[index]
        let isPicked = index == picked
        let color = Palette.tabColor(index)
        return Button { onPick(index) } label: {
            VStack(spacing: 3) {
                Group {
                    if let image = tab.image {
                        Image(uiImage: image).renderingMode(.template).resizable().scaledToFit()
                    } else {
                        Image(systemName: "square.grid.2x2").resizable().scaledToFit()
                    }
                }
                .frame(width: 22, height: 22)
                Text(tab.title.isEmpty ? "Tab \(index + 1)" : tab.title)
                    .font(.system(size: 10.5, weight: .semibold)).lineLimit(1)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundStyle(isPicked ? color : visited.contains(index) ? Color(hex: 0x9095A8) : Color(hex: 0x4A4E5E))
            .background(RoundedRectangle(cornerRadius: 18).fill(isPicked ? color.opacity(0.15) : .clear))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab.title)
        .accessibilityAddTraits(isPicked ? .isSelected : [])
    }
}

/// One tab's screens, drawn from a ``MapLayout``.
struct TreeView: View {
    let layout: MapLayout
    let current: String?
    let color: Color
    /// Where the tab bar button sits, to draw the dotted link down to the first screen.
    let linkX: CGFloat?

    private static let top: CGFloat = 36

    var body: some View {
        ZStack(alignment: .topLeading) {
            Canvas { context, _ in
                if let linkX, let root = layout.boxes.first {
                    var path = Path()
                    let end = CGPoint(x: root.frame.midX, y: Self.top)
                    path.move(to: CGPoint(x: linkX, y: 0))
                    path.addCurve(to: end, control1: CGPoint(x: linkX, y: 20), control2: CGPoint(x: end.x, y: 14))
                    context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [1, 5]))
                }
                for line in layout.lines {
                    let from = CGPoint(x: line.from.x, y: line.from.y + Self.top)
                    let to = CGPoint(x: line.to.x, y: line.to.y + Self.top)
                    // Bend in the gap just above the screen, so lines that skip a wrapped row
                    // run straight down between its boxes and the label sits next to its screen.
                    let middle = to.y - MapLayout.rowGap / 2
                    var path = Path()
                    path.move(to: from)
                    path.addLine(to: CGPoint(x: from.x, y: middle - MapLayout.rowGap / 2 + 4))
                    path.addCurve(to: to, control1: CGPoint(x: from.x, y: middle), control2: CGPoint(x: to.x, y: middle))
                    let style = Palette.line(line.kind)
                    context.stroke(path, with: .color(style.color),
                                   style: StrokeStyle(lineWidth: style.width, lineCap: .round, dash: style.dash))
                    context.draw(
                        Text(Palette.label(line.kind)).font(.system(size: 10.5, weight: .medium))
                            .foregroundColor(line.kind == .push ? Color(hex: 0x6F7486) : style.color),
                        at: CGPoint(x: to.x + 8, y: to.y - 10), anchor: .leading
                    )
                }
            }
            ForEach(layout.boxes, id: \.name) { box in
                ScreenBox(box: box, isCurrent: box.name == current, color: color)
                    .frame(width: box.frame.width, height: box.frame.height)
                    .offset(x: box.frame.minX, y: box.frame.minY + Self.top)
                    .id(box.name)
            }
        }
        .frame(height: layout.height + Self.top, alignment: .topLeading)
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }
}

/// One screen on the map: how it opened, its name, and how often it was opened.
struct ScreenBox: View {
    let box: MapLayout.Box
    let isCurrent: Bool
    let color: Color

    var body: some View {
        let isRoot = box.kind == .root
        HStack(spacing: 8) {
            Text(Palette.mark(box.kind))
                .font(.system(size: 13, weight: .heavy))
                .frame(width: 30, height: 30)
                .foregroundStyle(isCurrent ? .white : isRoot ? color : Palette.line(box.kind).color)
                .background(RoundedRectangle(cornerRadius: 10).fill(
                    isCurrent ? color : isRoot ? color.opacity(0.2) : Palette.chip(box.kind)
                ))
            Text(box.name).font(.system(size: 13, weight: .semibold)).lineLimit(1).truncationMode(.tail)
            Spacer(minLength: 0)
            Text(isCurrent ? "you" : "\(box.visits)×")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(isCurrent ? Color(hex: 0x5A5F70) : Color(hex: 0x6F7486))
        }
        .padding(.leading, 6).padding(.trailing, 10)
        .foregroundStyle(isCurrent ? Color(hex: 0x0B0C10) : Color(hex: 0xE6E8F0))
        .background(RoundedRectangle(cornerRadius: 14).fill(
            isCurrent ? Color(hex: 0xF2F3F7) : isRoot ? Color(hex: 0x1C2030) : Color(hex: 0x171A24)
        ))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(
            isCurrent ? color.opacity(0.2) : isRoot ? color.opacity(0.53) : Color.white.opacity(0.1),
            lineWidth: isCurrent ? 5 : isRoot ? 1.5 : 1
        ))
        .shadow(color: isCurrent ? color.opacity(0.33) : .clear, radius: 13)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        let how = box.kind == .root ? "first screen" : Palette.label(box.kind)
        return "\(box.name), \(how), opened \(box.visits) times\(isCurrent ? ", you are here" : "")"
    }
}

struct RoundButton: View {
    let symbol: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Color(hex: 0xC9CCD8))
                .frame(width: 40, height: 40)
                .background(Circle().fill(Color.white.opacity(0.06)))
                .overlay(Circle().stroke(Color.white.opacity(0.1), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

private struct Note: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 14))
            .foregroundStyle(Palette.secondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 40)
            .padding(.top, 60)
            .frame(maxWidth: .infinity)
    }
}

/// The map's colors and the words and marks for each kind of screen change.
enum Palette {
    static let background = RadialGradient(
        colors: [Color(hex: 0x1A1D2B), Color(hex: 0x0B0C10)],
        center: .top, startRadius: 0, endRadius: 520
    )
    static let text = Color(hex: 0xF2F3F7)
    static let secondary = Color(hex: 0x8B90A3)
    static let bar = Color(hex: 0x151826)
    static let barBorder = Color(hex: 0x8FA3FF, opacity: 0.45)
    static let tabColors: [Color] = [0x6E8BFF, 0x3DDBB0, 0xFFB84D, 0xFF8FCB, 0xB794FF].map { Color(hex: $0) }

    static func tabColor(_ index: Int) -> Color {
        tabColors[index % tabColors.count]
    }

    static func line(_ kind: ScreenEvent.Kind) -> (color: Color, width: CGFloat, dash: [CGFloat]) {
        switch kind {
        case .sheet: (Color(hex: 0xB794FF), 2, [3, 6])
        case .fullScreen: (Color(hex: 0xFF8FCB), 3.5, [])
        default: (Color(hex: 0xC9CCD8), 2, [])
        }
    }

    static func chip(_ kind: ScreenEvent.Kind) -> Color {
        switch kind {
        case .sheet: Color(hex: 0x3A2D5C)
        case .fullScreen: Color(hex: 0x5A2A44)
        default: Color(hex: 0x2A2E40)
        }
    }

    static func label(_ kind: ScreenEvent.Kind) -> String {
        switch kind {
        case .sheet: "sheet"
        case .fullScreen: "full screen"
        default: "pushed"
        }
    }

    static func mark(_ kind: ScreenEvent.Kind) -> String {
        switch kind {
        case .root: "◉"
        case .sheet: "▁"
        case .fullScreen: "⤢"
        default: "→"
        }
    }
}
