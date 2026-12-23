//
//  ScreenGraph+Explain.swift
//  Spyfy
//
//  Created by BOniani on 21/12/2026.
//

import Foundation

extension ScreenGraph {
    func explanation(of name: String, tab: String?) -> String {
        guard let node = node(name) else { return "" }
        let times = "It was opened \(node.visits == 1 ? "once" : "\(node.visits) times")."
        guard let opener = opener(of: name) else {
            return "\(startExplanation(of: name, tab: tab)) \(times)"
        }
        let others = otherOpeners(of: name)
        let also = others.isEmpty ? "" : " It was also opened from \(others.formatted(.list(type: .and).locale(Locale(identifier: "en"))))."
        return "\(openExplanation(opener, tab: tab)) \(times)\(also)"
    }

    private func startExplanation(of name: String, tab: String?) -> String {
        switch (sections.first == name, tab) {
        case (true, let tab?): "This is the first screen your app showed, in the \(tab) tab."
        case (true, nil): "This is the first screen your app showed."
        case (false, let tab?): "This is the first screen of the \(tab) tab. Tap \(tab) in the tab bar to get here."
        case (false, nil): "This screen was shown on its own, not opened from another screen."
        }
    }

    private func openExplanation(_ opener: Opener, tab: String?) -> String {
        let from = opener.screen
        let inside = tab.map { ", inside the \($0) tab" } ?? ""
        return switch opener.kind {
        case .sheet:
            "It slid up as a sheet over \(from)\(inside). Swipe it down or tap a close button to go back to \(from)."
        case .fullScreen:
            "It covered the whole screen, opened from \(from)\(inside). There is no swipe down: it needs a close button to go back to \(from)."
        default:
            "It was pushed from \(from)\(inside). The back button takes you back to \(from)."
        }
    }

    private func otherOpeners(of name: String) -> [String] {
        var seen: Set<String> = [opener(of: name)?.screen ?? name]
        return edges.filter { $0.to == name && seen.insert($0.from).inserted }.map(\.from)
    }
}
