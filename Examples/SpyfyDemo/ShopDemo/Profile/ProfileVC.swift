//
//  ProfileVC.swift
//  ShopDemo
//
//  Created by BOniani on 22/12/2026.
//

import UIKit

final class ProfileVC: ListVC {
    var onTrackOrder: (() -> Void)?
    var onSettings: (() -> Void)?

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Profile"
        rows = [
            Row(title: "Track my order", symbol: "shippingbox.fill", color: .systemBrown) { [weak self] in self?.onTrackOrder?() },
            Row(title: "Settings", symbol: "gearshape.fill", color: .systemGray) { [weak self] in self?.onSettings?() },
        ]
    }
}
