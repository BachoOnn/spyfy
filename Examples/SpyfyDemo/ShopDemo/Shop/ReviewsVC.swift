//
//  ReviewsVC.swift
//  ShopDemo
//
//  Created by BOniani on 22/12/2026.
//

import UIKit

final class ReviewsVC: ListVC {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Reviews"
        rows = [
            Row(title: "Great on wet rocks", detail: "★★★★★", symbol: "text.bubble.fill", color: .systemYellow),
            Row(title: "Fits a bit small", detail: "★★★★", symbol: "text.bubble.fill", color: .systemYellow),
        ]
    }
}
