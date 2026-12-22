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
    @State private var opened: OpenedScreen?
    @State private var searching = false
    @State private var query = ""
    @State private var glowing: String?
    @State private var scrollTarget: ScrollTarget?
    @FocusState private var searchFocused: Bool

    private var graph: ScreenGraph { tracker.graph }

    var body: some View {
        VStack(spacing: 0) {
            if searching { searchHeader } else { header }
            if !tracker.tabs.isEmpty {
                TabBarNode(tabs: cells, picked: shownTab, visited: visitedCells, leaking: leakingCells, onPick: pick)
                    .padding(.top, 20)
            }
            GeometryReader { proxy in
                ScrollViewReader { scroller in
                    ScrollView(.vertical, showsIndicators: false) {
                        content(width: proxy.size.width)
                            .padding(.bottom, 60)
                    }
                    .onChange(of: scrollTarget) { target in
                        guard let target else { return }
                        withAnimation(.easeInOut(duration: 0.35)) { scroller.scrollTo(target.name, anchor: .center) }
                    }
                }
            }
        }
        .overlay(alignment: .top) { if searching { results } }
        .background(Palette.background.ignoresSafeArea())
        .foregroundStyle(Palette.text)
        .environment(\.colorScheme, .dark)
        .sheet(isPresented: $showsInfo) { InfoSheet() }
        .sheet(item: $opened) { screen in
            ScreenSheet(graph: graph, name: screen.name, tab: tabName(ofScreen: screen.name),
                        tabCount: tracker.tabs.count, tabNumber: tabNumber(ofScreen: screen.name),
                        leaked: tracker.leaks[screen.name] ?? 0)
        }
        .task {
            if let current = graph.current { scrollTarget = ScrollTarget(name: current) }
        }
    }

    // MARK: - Parts

    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Text("Screens").font(.system(size: 30, weight: .bold)).tracking(-0.9)
                    .lineLimit(1).minimumScaleFactor(0.7)
                Spacer()
                RoundButton(symbol: "magnifyingglass", label: "Find a screen") {
                    searching = true
                    searchFocused = true
                }
                if !graph.nodes.isEmpty { shareMenu }
                RoundButton(symbol: "info", label: "How to read the map") { showsInfo = true }
                RoundButton(symbol: "xmark", label: "Close") { onClose() }
            }
            HStack(spacing: 4) {
                Text(graph.nodes.count == 1 ? "1 screen" : "\(graph.nodes.count) screens").foregroundStyle(Palette.secondary)
                if !tracker.leaks.isEmpty {
                    Text("· \(tracker.leaks.count) didn't close").foregroundStyle(Palette.leak)
                }
            }
            .font(.system(size: 13.5))
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
    }

    private var shareMenu: some View {
        Menu {
            ShareLink(item: MapPicture(graph: graph, parts: pictureParts, leaks: Set(tracker.leaks.keys)),
                      preview: SharePreview("Screen map", image: MapPicture.icon)) {
                Label("Picture", systemImage: "photo")
            }
            ShareLink(item: graph.mermaid(titles: sectionTitles, leaks: Set(tracker.leaks.keys))) {
                Label("Mermaid text", systemImage: "text.alignleft")
            }
        } label: {
            RoundIcon(symbol: "square.and.arrow.up")
        }
        .accessibilityLabel("Share the map")
    }

    /// The tab name of each section, for sharing. Sections outside the tab bar have none.
    private var sectionTitles: [String: String] {
        Dictionary(uniqueKeysWithValues: graph.sections.compactMap { section in
            tabName(ofScreen: section).map { (section, $0) }
        })
    }

    /// Tabs in the order of the tab bar, then the sections outside it.
    private var pictureParts: [MapPicture.Part] {
        graph.sections
            .map { ($0, cell(ofScreen: $0) ?? 0) }
            .sorted { $0.1 < $1.1 }
            .map { MapPicture.Part(section: $0, title: sectionTitles[$0], color: Palette.tabColor($1)) }
    }

    private var searchHeader: some View {
        HStack(spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Palette.secondary)
                TextField("Find a screen", text: $query)
                    .font(.system(size: 16))
                    .focused($searchFocused)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.search)
                    .onSubmit { if let first = graph.search(query).first { jump(to: first.name) } }
                if !query.isEmpty {
                    Button { query = "" } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(Color(hex: 0x4A4E5E))
                    }
                    .accessibilityLabel("Clear")
                }
            }
            .padding(.horizontal, 14)
            .frame(height: 44)
            .background(Capsule().fill(Color(hex: 0x1E2130)))
            .overlay(Capsule().stroke(Color(hex: 0x8FA3FF, opacity: 0.55), lineWidth: 1.5))
            Button("Cancel", action: endSearch)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color(hex: 0xB4C3FF))
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
    }

    @ViewBuilder
    private var results: some View {
        let hits = graph.search(query)
        ZStack(alignment: .top) {
            Color(hex: 0x05060A, opacity: 0.66).ignoresSafeArea().onTapGesture(perform: endSearch)
            if !query.trimmingCharacters(in: .whitespaces).isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    Text(resultsTitle(hits))
                        .font(.system(size: 11.5, weight: .semibold)).tracking(0.6)
                        .foregroundStyle(Palette.secondary)
                        .padding(.horizontal, 16).padding(.top, 12).padding(.bottom, 6)
                    ScrollView {
                        VStack(spacing: 0) {
                            ForEach(hits, id: \.name) { node in
                                SearchRow(node: node, query: query, graph: graph, tab: tabName(ofScreen: node.name),
                                          color: tabNumber(ofScreen: node.name).map { Palette.tabColor($0 - 1) } ?? Palette.tabColors[0]) {
                                    jump(to: node.name)
                                }
                            }
                        }
                    }
                    // Half a row more, so it shows that the list goes on.
                    .frame(maxHeight: 58 * 5.5)
                    .fixedSize(horizontal: false, vertical: true)
                    Text(hits.isEmpty ? "Only screens you opened are on the map." : "Tap one to jump to it on the map.")
                        .font(.system(size: 12)).foregroundStyle(Color(hex: 0x6F7486))
                        .padding(.horizontal, 16).padding(.vertical, 10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .overlay(alignment: .top) { Divider().overlay(Color.white.opacity(0.06)) }
                }
                .background(RoundedRectangle(cornerRadius: 20).fill(Color(hex: 0x171A24)))
                .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.white.opacity(0.1), lineWidth: 1))
                .shadow(color: .black.opacity(0.5), radius: 25, y: 20)
                .padding(.horizontal, 16)
            }
        }
        .padding(.top, 70)
    }

    @ViewBuilder
    private func content(width: CGFloat) -> some View {
        if graph.nodes.isEmpty {
            Note(text: "No screens yet. Move around your app and they show up here.")
        } else if tracker.tabs.isEmpty {
            VStack(spacing: 40) {
                ForEach(graph.sections, id: \.self) { section in
                    tree(section: section, width: width, color: Palette.tabColors[0], linkX: nil)
                }
            }
            .padding(.top, 28)
        } else if shownTab == tracker.tabs.count, !otherSections.isEmpty {
            VStack(spacing: 40) {
                ForEach(otherSections, id: \.self) { section in
                    tree(section: section, width: width, color: Palette.tabColor(tracker.tabs.count), linkX: nil)
                }
            }
            .padding(.top, 28)
        } else if let tab = shownTab, let section = section(of: tab) {
            tree(section: section, width: width, color: Palette.tabColor(tab),
                 linkX: TabBarNode.centerX(of: tab, count: cells.count, width: width))
        } else {
            Note(text: "You haven't opened this tab yet. Open it in your app and its screens show up here.")
        }
    }

    private func tree(section: String, width: CGFloat, color: Color, linkX: CGFloat?) -> some View {
        TreeView(layout: MapLayout(graph: graph, section: section, width: width),
                 current: graph.current, leaking: Set(tracker.leaks.keys), glowing: glowing, color: color, linkX: linkX) { opened = OpenedScreen(name: $0) }
    }

    // MARK: - Actions

    /// Picking the tab that is already shown scrolls back to where you are.
    private func pick(_ tab: Int) {
        if tab == shownTab, let current = graph.current, cell(ofScreen: current) == tab {
            scrollTarget = ScrollTarget(name: current)
        }
        pickedTab = tab
    }

    /// Shows the screen's tab, scrolls to it and makes it glow for a moment.
    private func jump(to name: String) {
        endSearch()
        if let cell = cell(ofScreen: name) { pickedTab = cell }
        glowing = name
        DispatchQueue.main.async { scrollTarget = ScrollTarget(name: name) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            if glowing == name { withAnimation { glowing = nil } }
        }
    }

    private func endSearch() {
        searchFocused = false
        searching = false
        query = ""
    }

    // MARK: - Tabs

    /// The tab the user picked, or the tab the app is showing now.
    private var shownTab: Int? {
        if let pickedTab { return pickedTab }
        guard let current = graph.current else { return nil }
        return cell(ofScreen: current)
    }

    /// Screens shown outside the tab bar, such as a sign-in flow before it appears.
    private var otherSections: [String] {
        tracker.tabs.isEmpty ? [] : graph.sections.filter { tracker.tabIndex[$0] == nil }
    }

    /// The tab bar's buttons, plus "Other" when some screens live outside the tab bar.
    private var cells: [ScreenTracker.TabItem] {
        tracker.tabs + (otherSections.isEmpty ? [] : [.init(title: "Other", image: UIImage(systemName: "square.on.square"))])
    }

    private var visitedCells: Set<Int> {
        Set(tracker.tabIndex.values).union(otherSections.isEmpty ? [] : [tracker.tabs.count])
    }

    private var leakingCells: Set<Int> {
        Set(tracker.leaks.keys.compactMap(cell(ofScreen:)))
    }

    /// The tab bar button a screen is under: its tab, or "Other".
    private func cell(ofScreen name: String) -> Int? {
        guard let node = graph.node(name) else { return nil }
        return tracker.tabIndex[node.section] ?? (tracker.tabs.isEmpty ? nil : tracker.tabs.count)
    }

    private func section(of tab: Int) -> String? {
        tracker.tabIndex.first { $0.value == tab }?.key
    }

    /// The screen's tab, counted from 1.
    private func tabNumber(ofScreen name: String) -> Int? {
        graph.node(name).flatMap { tracker.tabIndex[$0.section] }.map { $0 + 1 }
    }

    private func tabName(ofScreen name: String) -> String? {
        guard let number = tabNumber(ofScreen: name), number <= tracker.tabs.count else { return nil }
        let title = tracker.tabs[number - 1].title
        return title.isEmpty ? "tab \(number)" : title
    }

    private func resultsTitle(_ hits: [ScreenGraph.Node]) -> String {
        if hits.isEmpty { return "NO SCREENS FOUND" }
        let tabs = Set(hits.map(\.section)).count
        let screens = hits.count == 1 ? "1 SCREEN" : "\(hits.count) SCREENS"
        guard !tracker.tabs.isEmpty else { return screens }
        return screens + (tabs == 1 ? " IN 1 TAB" : " IN \(tabs) TABS")
    }
}

private struct OpenedScreen: Identifiable {
    let name: String
    var id: String { name }
}

/// A request to scroll to a screen. A new one scrolls again, even to the same screen.
private struct ScrollTarget: Equatable {
    let name: String
    let id = UUID()
}

/// One search result: how the screen opened, its name with the match in bold, and where it lives.
private struct SearchRow: View {
    let node: ScreenGraph.Node
    let query: String
    let graph: ScreenGraph
    let tab: String?
    let color: Color
    let action: () -> Void

    var body: some View {
        let kind = graph.opener(of: node.name)?.kind ?? .root
        Button(action: action) {
            HStack(spacing: 12) {
                Text(Palette.mark(kind))
                    .font(.system(size: 13, weight: .heavy))
                    .foregroundStyle(kind == .root ? color : Palette.line(kind).color)
                    .frame(width: 30, height: 30)
                    .background(RoundedRectangle(cornerRadius: 10).fill(kind == .root ? color.opacity(0.2) : Palette.chip(kind)))
                VStack(alignment: .leading, spacing: 2) {
                    highlighted.font(.system(size: 15)).lineLimit(1).minimumScaleFactor(0.75)
                    HStack(spacing: 6) {
                        Circle().fill(color).frame(width: 7, height: 7)
                        Text(whereText).font(.system(size: 12)).foregroundStyle(Palette.secondary).lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "arrow.up.right").font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color(hex: 0x6F7486))
            }
            .padding(.horizontal, 16)
            .frame(height: 58)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .top) { Divider().overlay(Color.white.opacity(0.06)) }
    }

    private var highlighted: Text {
        let name = node.name
        guard let range = name.range(of: query.trimmingCharacters(in: .whitespaces), options: .caseInsensitive) else {
            return Text(name).foregroundColor(Color(hex: 0xC9CCD8))
        }
        return Text(name[..<range.lowerBound]).foregroundColor(Color(hex: 0xC9CCD8))
            + Text(name[range]).bold().foregroundColor(.white)
            + Text(name[range.upperBound...]).foregroundColor(Color(hex: 0xC9CCD8))
    }

    private var whereText: String {
        let place = tab.map { "\($0) tab" }
        guard let opened = graph.opener(of: node.name) else {
            return [place, "first screen"].compactMap { $0 }.joined(separator: " · ")
        }
        let how = "\(Palette.label(opened.kind)) from \(opened.screen)"
        return [place, how].compactMap { $0 }.joined(separator: " · ")
    }
}

/// The app's tab bar drawn as one node. Its buttons shrink to fit and pick the tab to show.
struct TabBarNode: View {
    let tabs: [ScreenTracker.TabItem]
    let picked: Int?
    let visited: Set<Int>
    /// Tabs with a screen that didn't close.
    let leaking: Set<Int>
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
                .overlay(alignment: .topTrailing) {
                    if leaking.contains(index) {
                        Circle().fill(Palette.leak).frame(width: 9, height: 9).offset(x: 5, y: -3)
                    }
                }
                Text(tab.title.isEmpty ? "Tab \(index + 1)" : tab.title)
                    .font(.system(size: 10.5, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.75)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundStyle(isPicked ? color : visited.contains(index) ? Color(hex: 0x9095A8) : Color(hex: 0x4A4E5E))
            .background(RoundedRectangle(cornerRadius: 18).fill(isPicked ? color.opacity(0.15) : .clear))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(leaking.contains(index) ? "\(tab.title), has a screen that didn't close" : tab.title)
        .accessibilityAddTraits(isPicked ? .isSelected : [])
    }
}

/// One tab's screens, drawn from a ``MapLayout``.
struct TreeView: View {
    let layout: MapLayout
    let current: String?
    /// Screens still in memory after they left.
    let leaking: Set<String>
    /// A screen to light up for a moment, after jumping to it from search.
    let glowing: String?
    let color: Color
    /// Where the tab bar button sits, to draw the dotted link down to the first screen.
    let linkX: CGFloat?
    let onTap: (String) -> Void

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
                    // On the side the line doesn't come from, so the line never crosses it.
                    let fromRight = to.x < from.x
                    context.draw(
                        Text(Palette.label(line.kind)).font(.system(size: 10.5, weight: .medium))
                            .foregroundColor(line.kind == .push ? Color(hex: 0x6F7486) : style.color),
                        at: CGPoint(x: to.x + (fromRight ? -8 : 8), y: to.y - 10), anchor: fromRight ? .trailing : .leading
                    )
                }
            }
            ForEach(layout.boxes) { box in
                Button { onTap(box.name) } label: {
                    ScreenBox(box: box, isCurrent: box.name == current && !box.isRepeat,
                              isLeaking: leaking.contains(box.name) && !box.isRepeat,
                              isGlowing: box.name == glowing && !box.isRepeat, color: color)
                }
                .buttonStyle(.plain)
                    .frame(width: box.frame.width, height: box.frame.height)
                    .offset(x: box.frame.minX, y: box.frame.minY + Self.top)
                    .id(box.id)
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
    let isLeaking: Bool
    let isGlowing: Bool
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
            Text(ScreenName.label(box.name)).font(.system(size: 12, weight: .semibold))
                .lineLimit(2).minimumScaleFactor(0.75).truncationMode(.tail)
            Spacer(minLength: 0)
            Text(isCurrent ? "you" : box.isRepeat ? "↑" : "\(box.visits)×")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(isCurrent ? Color(hex: 0x5A5F70) : Color(hex: 0x6F7486))
        }
        .padding(.leading, 6).padding(.trailing, 10).padding(.vertical, 4)
        .foregroundStyle(isCurrent ? Color(hex: 0x0B0C10) : Color(hex: 0xE6E8F0))
        .background(RoundedRectangle(cornerRadius: 14).fill(
            isCurrent ? Color(hex: 0xF2F3F7) : isRoot ? Color(hex: 0x1C2030) : box.isRepeat ? .clear : Color(hex: 0x171A24)
        ))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(
            isCurrent ? color.opacity(0.2) : isRoot || box.isRepeat ? color.opacity(0.53) : Color.white.opacity(0.1),
            style: StrokeStyle(lineWidth: isCurrent ? 5 : isRoot ? 1.5 : 1, dash: box.isRepeat ? [4, 4] : [])
        ))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(isLeaking ? Palette.leak : .clear, lineWidth: 2))
        .overlay(alignment: .topTrailing) {
            // On the corner, so it takes no room from the name.
            if isLeaking {
                Text("!").font(.system(size: 11, weight: .heavy)).foregroundStyle(.white)
                    .frame(width: 18, height: 18).background(Circle().fill(Palette.leak))
                    .offset(x: 5, y: -7)
            }
        }
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(isGlowing ? color : .clear, lineWidth: 2))
        .shadow(color: isCurrent || isGlowing ? color.opacity(isGlowing ? 0.7 : 0.33) : .clear, radius: isGlowing ? 18 : 13)
        .scaleEffect(isGlowing ? 1.04 : 1)
        .animation(.easeOut(duration: 0.25), value: isGlowing)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        if box.isRepeat { return "\(box.name), continued from above" }
        return Self.spoken(name: box.name, kind: box.kind, visits: box.visits, isCurrent: isCurrent, isLeaking: isLeaking)
    }

    /// What VoiceOver reads for a screen box.
    static func spoken(name: String, kind: ScreenEvent.Kind, visits: Int, isCurrent: Bool, isLeaking: Bool = false) -> String {
        let how = kind == .root ? "first screen" : Palette.label(kind)
        let times = visits == 1 ? "once" : "\(visits) times"
        return "\(name), \(how), opened \(times)\(isCurrent ? ", you are here" : "")\(isLeaking ? ", didn't close" : "")"
    }
}

struct RoundButton: View {
    let symbol: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) { RoundIcon(symbol: symbol) }
            .buttonStyle(.plain)
            .accessibilityLabel(label)
    }
}

/// The look of a round button, also used for the share menu.
private struct RoundIcon: View {
    let symbol: String

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 14, weight: .bold))
            .foregroundStyle(Color(hex: 0xC9CCD8))
            .frame(width: 40, height: 40)
            .background(Circle().fill(Color.white.opacity(0.06)))
            .overlay(Circle().stroke(Color.white.opacity(0.1), lineWidth: 1))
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
    static let leak = Color(hex: 0xFF5C5C)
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
