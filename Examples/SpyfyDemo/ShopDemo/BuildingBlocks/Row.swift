//
//  Row.swift
//  ShopDemo
//
//  Created by BOniani on 22/12/2026.
//

import UIKit

struct Row {
    var title: String
    var detail: String?
    var symbol: String
    var color: UIColor
    var action: (() -> Void)?

    init(title: String, detail: String? = nil, symbol: String, color: UIColor, action: (() -> Void)? = nil) {
        self.title = title
        self.detail = detail
        self.symbol = symbol
        self.color = color
        self.action = action
    }

    init(_ product: Product, action: (() -> Void)? = nil) {
        self.init(title: product.name, detail: product.price, symbol: product.symbol, color: product.color, action: action)
    }
}
