//
//  ProductVC.swift
//  ShopDemo
//
//  Created by BOniani on 22/12/2026.
//

import UIKit

final class ProductVC: StackVC {
    var onReviews: (() -> Void)?
    var onSizeGuide: (() -> Void)?
    var onPhoto: (() -> Void)?
    var onAddToBag: (() -> Void)?
    private let product: Product

    init(product: Product) {
        self.product = product
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = product.name
        add(picture(of: product, height: 220))
        add(label(product.price, style: .title1))
        add(button("Add to bag", filled: true) { [weak self] in self?.onAddToBag?() })
        add(button("See photo") { [weak self] in self?.onPhoto?() })
        add(button("Size guide") { [weak self] in self?.onSizeGuide?() })
        add(button("Reviews") { [weak self] in self?.onReviews?() })
    }
}
