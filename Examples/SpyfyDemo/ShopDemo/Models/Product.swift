//
//  Product.swift
//  ShopDemo
//
//  Created by BOniani on 22/12/2026.
//

import UIKit

struct Product {
    let name: String
    let price: String
    let symbol: String
    let color: UIColor

    static let all = [
        Product(name: "Trail Shoes", price: "$89", symbol: "shoe.fill", color: .systemOrange),
        Product(name: "Rain Jacket", price: "$120", symbol: "cloud.rain.fill", color: .systemBlue),
        Product(name: "Backpack", price: "$65", symbol: "backpack.fill", color: .systemGreen),
        Product(name: "Headlamp", price: "$32", symbol: "flashlight.on.fill", color: .systemPurple),
    ]
}
