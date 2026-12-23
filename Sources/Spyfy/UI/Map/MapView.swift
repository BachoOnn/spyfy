//
//  MapView.swift
//  Spyfy
//
//  Created by BOniani on 21/12/2026.
//

import SwiftUI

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

    private var tabs: MapTabs { MapTabs(tracker) }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            if !tabs.items.isEmpty {
                TabBarNode(tabs: tabs.cells, picked: shownTab, visited: tabs.visitedCells,
                           leaking: tabs.leakingCells, onPick: pick)
                    .padding(.top, 20)
            }
            map
        }
        .overlay(alignment: .top) {
            if searching { SearchResults(query: query, tabs: tabs, onPick: jump, onCancel: endSearch) }
        }
        .background(Theme.background.ignoresSafeArea())
        .foregroundStyle(Color(.textPrimary))
        .environment(\.colorScheme, .dark)
        .sheet(isPresented: $showsInfo) { InfoSheet() }
        .sheet(item: $opened) { ScreenSheet(name: $0.name, tabs: tabs) }
        .task {
            if let current = tracker.graph.current { scrollTarget = ScrollTarget(name: current) }
        }
    }

    @ViewBuilder
    private var topBar: some View {
        if searching {
            SearchHeader(query: $query, isFocused: $searchFocused, onSubmit: jumpToFirstResult, onCancel: endSearch)
        } else {
            MapHeader(tabs: tabs, onSearch: startSearch, onInfo: { showsInfo = true }, onClose: onClose)
        }
    }

    private var map: some View {
        GeometryReader { proxy in
            ScrollViewReader { scroller in
                ScrollView(.vertical, showsIndicators: false) {
                    MapContent(tabs: tabs, shownTab: shownTab, glowing: glowing, width: proxy.size.width) {
                        opened = OpenedScreen(name: $0)
                    }
                    .padding(.bottom, 60)
                }
                .onChange(of: scrollTarget) { target in
                    guard let target else { return }
                    withAnimation(.easeInOut(duration: 0.35)) { scroller.scrollTo(target.name, anchor: .center) }
                }
            }
        }
    }

    private var shownTab: Int? {
        pickedTab ?? tracker.graph.current.flatMap(tabs.cell(of:))
    }

    // MARK: - Actions

    /// Picking the tab that is already shown scrolls back to where you are.
    private func pick(_ tab: Int) {
        if tab == shownTab, let current = tracker.graph.current, tabs.cell(of: current) == tab {
            scrollTarget = ScrollTarget(name: current)
        }
        pickedTab = tab
    }

    private func startSearch() {
        searching = true
        searchFocused = true
    }

    private func endSearch() {
        searchFocused = false
        searching = false
        query = ""
    }

    private func jumpToFirstResult() {
        if let first = tracker.graph.search(query).first { jump(to: first.name) }
    }

    private func jump(to name: String) {
        endSearch()
        if let cell = tabs.cell(of: name) { pickedTab = cell }
        glowing = name
        DispatchQueue.main.async { scrollTarget = ScrollTarget(name: name) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            if glowing == name { withAnimation { glowing = nil } }
        }
    }
}

private struct OpenedScreen: Identifiable {
    let name: String
    var id: String { name }
}

/// A new target scrolls again, even to the same screen.
private struct ScrollTarget: Equatable {
    let name: String
    let id = UUID()
}
