//
//  SettingsVC.swift
//  ShopDemo
//
//  Created by BOniani on 22/12/2026.
//

import UIKit

final class SettingsVC: ListVC {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Settings"
        rows = [Row(title: "Notifications", detail: "On", symbol: "bell.fill", color: .systemRed)]
    }
}
