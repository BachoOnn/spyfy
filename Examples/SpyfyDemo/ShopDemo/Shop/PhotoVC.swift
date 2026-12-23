//
//  PhotoVC.swift
//  ShopDemo
//
//  Created by BOniani on 22/12/2026.
//

import UIKit

final class PhotoVC: StackVC {
    var onClose: (() -> Void)?
    private let product: Product

    init(product: Product) {
        self.product = product
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        add(picture(of: product, height: 480))
        add(button("Close") { [weak self] in self?.onClose?() })
    }
}
