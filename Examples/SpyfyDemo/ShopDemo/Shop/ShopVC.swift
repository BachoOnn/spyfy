//
//  ShopVC.swift
//  ShopDemo
//
//  Created by BOniani on 22/12/2026.
//

import UIKit

final class ShopVC: ListVC {
    var onSelect: ((Product) -> Void)?

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Shop"
        rows = Product.all.map { product in
            Row(product) { [weak self] in self?.onSelect?(product) }
        }
    }
}
