//
//  Coordinators.swift
//  ShopDemo
//
//  Created by BOniani on 22/12/2026.
//

import UIKit

// Coordinators own the navigation. The screens never push or present anything themselves, they
// only say what the user did, and a coordinator decides which screen comes next.

/// Builds the tab bar and keeps one coordinator per tab.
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

/// Shop tab: products, product details, reviews, size guide and photo.
@MainActor
final class ShopCoordinator {
    let navigation = UINavigationController()
    var onAddToBag: ((Product) -> Void)?

    func start() {
        navigation.tabBarItem = UITabBarItem(title: "Shop", image: UIImage(systemName: "storefront.fill") ?? UIImage(systemName: "house.fill"), tag: 0)
        let shop = ShopVC()
        shop.onSelect = { [weak self] in self?.showProduct($0) }
        navigation.viewControllers = [shop]
    }

    private func showProduct(_ product: Product) {
        let screen = ProductVC(product: product)
        screen.onReviews = { [weak self] in self?.navigation.pushViewController(ReviewsVC(), animated: true) }
        screen.onSizeGuide = { [weak self] in self?.showSizeGuide() }
        screen.onPhoto = { [weak self] in self?.showPhoto(of: product) }
        screen.onAddToBag = { [weak self] in self?.onAddToBag?(product) }
        navigation.pushViewController(screen, animated: true)
    }

    private func showSizeGuide() {
        let guide = SizeGuideVC()
        guide.sheetPresentationController?.detents = [.medium()]
        guide.sheetPresentationController?.prefersGrabberVisible = true
        navigation.present(guide, animated: true)
    }

    private func showPhoto(of product: Product) {
        let photo = PhotoVC(product: product)
        photo.modalPresentationStyle = .fullScreen
        photo.onClose = { [weak self] in self?.navigation.dismiss(animated: true) }
        navigation.present(photo, animated: true)
    }
}

/// Bag tab. Checkout is a flow of its own, so it gets its own coordinator.
///
/// The checkout coordinator has to be let go when checkout ends, also when the sheet is swiped
/// away. Otherwise it keeps its screens in memory. Remove both `checkout = nil` lines to see Spyfy catch it.
@MainActor
final class BagCoordinator: NSObject, UIAdaptivePresentationControllerDelegate {
    let navigation = UINavigationController()
    private let bag = BagVC()
    private var checkout: CheckoutCoordinator?

    func start() {
        navigation.tabBarItem = UITabBarItem(title: "Bag", image: UIImage(systemName: "bag.fill"), tag: 1)
        bag.onCheckout = { [weak self] in self?.startCheckout() }
        navigation.viewControllers = [bag]
    }

    func add(_ product: Product) {
        bag.products.append(product)
    }

    private func startCheckout() {
        let checkout = CheckoutCoordinator()
        checkout.onFinish = { [weak self] in
            self?.bag.products = []
            self?.navigation.dismiss(animated: true)
            self?.checkout = nil
        }
        checkout.start()
        checkout.navigation.presentationController?.delegate = self
        self.checkout = checkout
        navigation.present(checkout.navigation, animated: true)
    }

    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
        checkout = nil
    }
}

/// Address, then payment, inside a sheet with its own navigation stack.
@MainActor
final class CheckoutCoordinator {
    let navigation = UINavigationController()
    var onFinish: (() -> Void)?

    func start() {
        let address = AddressVC()
        address.onContinue = { [weak self] in self?.showPayment() }
        navigation.viewControllers = [address]
    }

    private func showPayment() {
        let payment = PaymentVC()
        payment.onPay = { [weak self] in self?.onFinish?() }
        navigation.pushViewController(payment, animated: true)
    }
}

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
