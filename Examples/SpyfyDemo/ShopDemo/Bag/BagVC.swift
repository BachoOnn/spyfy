//
//  BagVC.swift
//  ShopDemo
//
//  Created by BOniani on 22/12/2026.
//

import UIKit

final class BagVC: ListVC {
    var onCheckout: (() -> Void)?
    var products: [Product] = [] {
        didSet { showProducts() }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Bag"
        showProducts()
    }

    private func showProducts() {
        rows = products.map { Row($0) } + [
            products.isEmpty
                ? Row(title: "Your bag is empty", symbol: "bag", color: .systemGray)
                : Row(title: "Check out", symbol: "creditcard.fill", color: .systemIndigo) { [weak self] in self?.onCheckout?() },
        ]
    }
}
