//
//  ScreenTracker.swift
//  Spyfy
//
//  Created by BOniani on 24/11/2026.
//

import SwiftUI
import UIKit

@MainActor
final class ScreenTracker: ObservableObject {
    struct TopScreen {
        let name: String
        weak var controller: UIViewController?
        let container: ObjectIdentifier
    }

    static let shared = ScreenTracker()

    private(set) var events: [ScreenEvent] = []
    @Published private(set) var graph = ScreenGraph()
    @Published private(set) var tabs: [TabItem] = []
    /// For the first screen of each tab, the index of its tab bar button.
    @Published private(set) var tabIndex: [String: Int] = [:]
    /// Screens still in memory after they left, and how many copies of each.
    @Published private(set) var leaks: [String: Int] = [:]

    var onEvent: ((ScreenEvent) -> Void)?
    var logsToConsole = true

    let leakCheck: LeakCheck
    var top: TopScreen?
    weak var window: UIWindow?
    weak var mainTabBar: UITabBarController?
    var lastTab: ObjectIdentifier?

    private var pendingTag: (name: String, date: Date)?
    private var printedNamingHint = false

    init(leakCheck: LeakCheck? = nil) {
        let leakCheck = leakCheck ?? LeakCheck()
        self.leakCheck = leakCheck
        leakCheck.onChange = { [weak self] in self?.noteLeak(of: $0, isLeaking: $1) }
    }

    // MARK: - Names

    /// Called by `.spyfy(_:)`. The next SwiftUI screen to appear takes this name.
    func tag(_ name: String) {
        pendingTag = (name, Date())
    }

    /// - Parameter isSkipped: The page never appeared, so a waiting tag isn't its own.
    func name(for controller: UIViewController, isSkipped: Bool = false) -> String? {
        if let stored = controller.screenName { return stored }
        guard ScreenDetector.isScreen(controller) else { return nil }
        let name = ScreenNamer.name(of: controller, isSkipped: isSkipped, tag: takeTag)
        controller.screenName = name
        return name
    }

    private func takeTag() -> String? {
        defer { pendingTag = nil }
        guard let tag = pendingTag, Date().timeIntervalSince(tag.date) < 1 else { return nil }
        return tag.name
    }

    // MARK: - Recording

    func record(_ screen: String, _ kind: ScreenEvent.Kind) {
        let event = ScreenEvent(screen: screen, kind: kind)
        events.append(event)
        graph.add(event)
        onEvent?(event)
        guard logsToConsole else { return }
        ConsoleLog.event(event)
        if screen == ScreenName.unnamed, !printedNamingHint {
            printedNamingHint = true
            ConsoleLog.namingHint()
        }
    }

    func settle(on screen: String) {
        graph.settle(on: screen)
    }

    func noteTab(of screen: String, in tabBar: UITabBarController) {
        // SwiftUI's TabView doesn't list its tabs in `viewControllers`, so read the bar's buttons.
        let buttons = tabBar.tabBar.items ?? []
        let items = buttons.map { TabItem(title: $0.title ?? "", image: $0.image) }
        if items != tabs { tabs = items }
        let selected = buttons.firstIndex { $0 === tabBar.tabBar.selectedItem } ?? tabBar.selectedIndex
        if graph.sections.contains(screen), tabIndex[screen] == nil, selected < items.count {
            tabIndex[screen] = selected
        }
    }

    private func noteLeak(of screen: String, isLeaking: Bool) {
        leaks = leakCheck.counts
        if logsToConsole { ConsoleLog.leak(of: screen, isLeaking: isLeaking) }
    }
}
