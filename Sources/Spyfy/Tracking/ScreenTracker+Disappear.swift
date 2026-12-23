//
//  ScreenTracker+Disappear.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import UIKit

extension ScreenTracker {
    func didDisappear(_ controller: UIViewController) {
        guard !ScreenDetector.isSpyfy(controller) else { return }
        if controller.isBeingDismissed { containerClosed(ObjectIdentifier(controller)) }
        guard let name = controller.screenName else { return }

        let dismissed = controller.lineage.contains { $0.isBeingDismissed }
        // `isMovingFromParent` stays true after a cancelled back swipe, so check the stack too.
        let stack = controller.parent as? UINavigationController
        let popped = controller.isMovingFromParent && stack?.viewControllers.contains(controller) != true
        guard let kind = TransitionClassifier.disappearKind(isMovingFromParent: popped, isBeingDismissed: dismissed) else {
            controller.screenState = .covered
            leakCheck.covered(controller)
            return
        }

        controller.screenState = nil
        if top?.controller === controller { top = nil }
        record(name, kind)
        settleOnVisibleScreen()
        leakCheck.left(controller, dismissed: dismissed)
    }

    /// When an app empties a stack and closes its sheet in one step, UIKit never reports that the
    /// page on top left, so this looks a moment later.
    private func containerClosed(_ container: ObjectIdentifier) {
        DispatchQueue.main.async { [weak self] in
            MainActor.assumeIsolated { self?.closeTopScreen(in: container) }
        }
    }

    private func closeTopScreen(in container: ObjectIdentifier) {
        guard let top, top.container == container, graph.current == top.name else { return }
        self.top = nil
        record(top.name, .dismiss)
        settleOnVisibleScreen()
        if let controller = top.controller {
            controller.screenState = nil
            leakCheck.left(controller, dismissed: true)
        }
    }

    private func settleOnVisibleScreen() {
        guard var shown = window?.rootViewController else { return }
        while let next = shown.presentedViewController, !next.isBeingDismissed { shown = next }
        if let name = visibleName(in: shown) { settle(on: name) }
    }

    private func visibleName(in controller: UIViewController) -> String? {
        if let tabs = controller as? UITabBarController { return tabs.selectedViewController.flatMap(visibleName) }
        if let stack = controller as? UINavigationController { return stack.topViewController.flatMap(visibleName) }
        return controller.screenName ?? controller.children.lazy.reversed().compactMap(visibleName).first
    }
}
