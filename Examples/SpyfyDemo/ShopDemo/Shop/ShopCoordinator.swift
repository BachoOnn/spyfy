//
//  ShopCoordinator.swift
//  ShopDemo
//
//  Created by BOniani on 22/12/2026.
//

import UIKit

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
