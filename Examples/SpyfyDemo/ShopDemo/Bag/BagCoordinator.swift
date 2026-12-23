//
//  BagCoordinator.swift
//  ShopDemo
//
//  Created by BOniani on 22/12/2026.
//

import UIKit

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
