//
//  PaymentVC.swift
//  ShopDemo
//
//  Created by BOniani on 22/12/2026.
//

import UIKit

final class PaymentVC: StackVC {
    var onPay: (() -> Void)?

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Payment"
        add(label("Pay when it arrives", style: .title2))
        add(button("Place order", filled: true) { [weak self] in self?.onPay?() })
    }
}
