//
//  ProfileCoordinator.swift
//  ShopDemo
//
//  Created by BOniani on 22/12/2026.
//

import UIKit

/// Profile tab: settings, and order tracking, which leaks on purpose.
@MainActor
final class ProfileCoordinator {
    let navigation = UINavigationController()

    func start() {
        navigation.tabBarItem = UITabBarItem(title: "Profile", image: UIImage(systemName: "person.fill"), tag: 2)
        let profile = ProfileVC()
        profile.onTrackOrder = { [weak self] in self?.navigation.pushViewController(TrackingVC(), animated: true) }
        profile.onSettings = { [weak self] in self?.navigation.pushViewController(SettingsVC(), animated: true) }
        navigation.viewControllers = [profile]
    }
}
