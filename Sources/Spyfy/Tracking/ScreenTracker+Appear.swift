//
//  ScreenTracker+Appear.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import UIKit

extension ScreenTracker {
    private struct Arrival {
        let isNew: Bool
        let container: UIViewController
        let tabBar: UITabBarController?
        let pagesBelow: [UIViewController]
        let presentationStyle: UIModalPresentationStyle?
        let switchedTab: Bool
        let isPushed: Bool
    }

    func didAppear(_ controller: UIViewController) {
        guard !ScreenDetector.isSpyfy(controller) else { return }
        let isNew = controller.screenName == nil
        guard let name = name(for: controller) else { return }
        let state = controller.screenState
        controller.screenState = .shown
        // UIKit reports a second appear when a back swipe is let go halfway.
        if state == .shown, graph.current == name { return }

        let arrival = arrival(of: controller, isNew: isNew, state: state)
        let recordedSkipped = recordSkippedPages(arrival)
        recordArrival(of: controller, name: name, arrival, isFirst: !recordedSkipped, isPushed: arrival.isPushed)

        window = arrival.container.viewIfLoaded?.window
        top = TopScreen(name: name, controller: controller, container: ObjectIdentifier(arrival.container))
    }

    private func arrival(of controller: UIViewController, isNew: Bool, state: UIViewController.ScreenState?) -> Arrival {
        let container = controller.outermostContainer
        let bar = controller.tabBarController
        let startsTabs = adoptMainTabBar(bar, in: container)
        // Tabs inside a sheet or full screen are not the app's tab bar.
        let tabBar = bar === mainTabBar ? bar : nil

        let stack = controller.parent as? UINavigationController
        let below = Array(stack?.viewControllers.prefix { $0 !== controller } ?? [])
        // A sheet reopened while it was still closing doesn't report `isBeingPresented`.
        let isReopened = state == nil && below.isEmpty && bar == nil && container.presentingViewController != nil
        let presented = controller.lineage.first { $0.isBeingPresented } ?? (isReopened ? container : nil)

        return Arrival(
            isNew: isNew,
            container: container,
            tabBar: tabBar,
            pagesBelow: below,
            presentationStyle: startsTabs ? nil : presented?.modalPresentationStyle,
            switchedTab: bar != nil && tabBar == nil ? isNew : noteSelectedTab(in: tabBar),
            isPushed: !below.isEmpty && (isNew || (controller.isMovingToParent && state != .covered))
        )
    }

    /// Apps may present their main tab bar after signing in. That is a new start, not a cover.
    private func adoptMainTabBar(_ bar: UITabBarController?, in container: UIViewController) -> Bool {
        let isInSheet = container.presentingViewController != nil
            && !TransitionClassifier.isFullScreen(container.modalPresentationStyle)
        let hasMainTabBar = mainTabBar.map(LeakCheck.isInUse) ?? false
        guard let bar, bar !== mainTabBar, !hasMainTabBar, !isInSheet else { return false }
        mainTabBar = bar
        lastTab = nil
        return true
    }

    private func noteSelectedTab(in tabBar: UITabBarController?) -> Bool {
        guard let tab = tabBar?.selectedViewController.map({ ObjectIdentifier($0) }) else { return false }
        defer { lastTab = tab }
        return lastTab != nil && tab != lastTab
    }

    /// UIKit never reports a page that gets covered before it finishes appearing, such as when an
    /// app selects a tab and pushes right away.
    private func recordSkippedPages(_ arrival: Arrival) -> Bool {
        guard arrival.isPushed else { return false }
        var recorded = false
        for page in arrival.pagesBelow
        where page.screenName == nil || (arrival.switchedTab && page === arrival.pagesBelow.last) {
            guard let name = name(for: page, isSkipped: true) else { continue }
            recordArrival(of: page, name: name, arrival, isFirst: !recorded, isPushed: page !== arrival.pagesBelow.first)
            page.screenState = .covered
            recorded = true
        }
        return recorded
    }

    /// Only the first screen recorded is the one that was presented or had its tab selected.
    private func recordArrival(of screen: UIViewController, name: String, _ arrival: Arrival, isFirst: Bool, isPushed: Bool) {
        let context = AppearContext(
            isFirstScreen: events.isEmpty,
            isNew: arrival.isNew && isFirst,
            presentationStyle: isFirst ? arrival.presentationStyle : nil,
            switchedTab: arrival.switchedTab && isFirst,
            isPushed: isPushed
        )
        if isPushed, let stack = screen.parent as? UINavigationController,
           let below = stack.viewControllers.prefix(while: { $0 !== screen }).last?.screenName {
            settle(on: below)
        }
        record(name, TransitionClassifier.appearKind(context))
        if let tabBar = arrival.tabBar { noteTab(of: name, in: tabBar) }
        let content = ScreenDetector.isHosting(screen) ? nil : ScreenDetector.wrappedContent(of: screen)
        leakCheck.appeared(content ?? screen, name: name)
    }
}
