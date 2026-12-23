//
//  AppCoordinator.swift
//  ShopDemo
//
//  Created by BOniani on 22/12/2026.
//

import UIKit

/// Builds the tab bar and keeps one coordinator per tab. Screens never push or present anything
/// themselves: they say what the user did, and a coordinator decides which screen comes next.
@MainActor
final class AppCoordinator {
    private let window: UIWindow
    private let tabBar = UITabBarController()
    private let shop = ShopCoordinator()
    private let bag = BagCoordinator()
    private let profile = ProfileCoordinator()

    init(window: UIWindow) {
        self.window = window
    }

    func start() {
        shop.start()
        bag.start()
        profile.start()
        shop.onAddToBag = { [weak self] product in self?.addToBag(product) }
        tabBar.viewControllers = [shop.navigation, bag.navigation, profile.navigation]
        window.rootViewController = tabBar
        window.makeKeyAndVisible()
    }

    private func addToBag(_ product: Product) {
        bag.add(product)
        tabBar.selectedIndex = 1
    }
}
