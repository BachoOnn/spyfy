//
//  AddressVC.swift
//  ShopDemo
//
//  Created by BOniani on 22/12/2026.
//

import UIKit

final class AddressVC: StackVC {
    var onContinue: (() -> Void)?

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Address"
        add(label("1 Mountain Road", style: .title2))
        add(button("Continue", filled: true) { [weak self] in self?.onContinue?() })
    }
}
