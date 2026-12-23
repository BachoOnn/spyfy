//
//  SizeGuideVC.swift
//  ShopDemo
//
//  Created by BOniani on 22/12/2026.
//

import UIKit

final class SizeGuideVC: StackVC {
    override func viewDidLoad() {
        super.viewDidLoad()
        add(label("Size guide", style: .title2))
        add(label("Between two sizes? Take the bigger one.", style: .body))
    }
}
